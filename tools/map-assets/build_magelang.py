"""Build GEOSIGA offline map assets for Kabupaten Magelang from OpenStreetMap.

One Overpass query (cached on disk), then:
  mobile/assets/map/magelang_base.bin  - roads, rivers, places for the simple vector base map
  mobile/assets/map/magelang_graph.bin - road graph for on-device A* (walk + motorbike)

Binary, little-endian, so the phone reads typed arrays instead of parsing JSON:
  base:  b"GSB1", then 4 line layers (major, minor, path, water): u32 count, per line u32 n + n*(i32 lng_e5, i32 lat_e5);
         places: u32 count, per place i32 lat_e5, i32 lng_e5, u8 rank, u8 len, utf-8 name
  graph: b"GSG1", u32 nodes, u32 edges, nodes i32 lat_e5,i32 lng_e5; edges i32 a, i32 b, u16 metres, u8 flags, u8 0
         flags: bit0 walk (both ways), bit1 motor a->b, bit2 motor b->a

Data (c) OpenStreetMap contributors, ODbL 1.0. Run: python -I tools/map-assets/build_magelang.py
"""

from __future__ import annotations

import argparse
import json
import logging
import math
import struct
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

logger = logging.getLogger(__name__)

Box = tuple[float, float, float, float]  # south, west, north, east

ROOT = Path(__file__).resolve().parents[2]
BOUNDARY = ROOT / "server/database/data/kabupaten-magelang.geojson"
OUT = ROOT / "mobile/assets/map"
OVERPASS = "https://overpass-api.de/api/interpreter"
QUERY_MARGIN_DEG = 0.03  # Overpass query area (cached)
KEEP_MARGIN_DEG = 0.01  # kept in assets: roads just across the border
SKIP_SERVICE = {"driveway", "parking_aisle", "drive-through"}

MAJOR = {"motorway", "trunk", "primary", "secondary", "motorway_link", "trunk_link", "primary_link", "secondary_link"}
MINOR = {"tertiary", "tertiary_link", "unclassified", "residential", "living_street", "service", "road", "track"}
FOOT_ONLY = {"path", "footway", "steps", "pedestrian", "bridleway", "cycleway"}
NO_FOOT = {"motorway", "motorway_link"}  # toll roads


def bbox(margin: float = KEEP_MARGIN_DEG) -> Box:
    geom = json.loads(BOUNDARY.read_text(encoding="utf-8"))["geometry"]
    rings = geom["coordinates"] if geom["type"] == "Polygon" else [r for p in geom["coordinates"] for r in p]
    lngs = [p[0] for r in rings for p in r]
    lats = [p[1] for r in rings for p in r]
    return min(lats) - margin, min(lngs) - margin, max(lats) + margin, max(lngs) + margin


def fetch(box: Box, cache: Path | None = None) -> dict:
    if cache and cache.exists():
        logger.info("Using cached Overpass response %s", cache)
        return json.loads(cache.read_text(encoding="utf-8"))
    s, w, n, e = box
    b = f"{s:.4f},{w:.4f},{n:.4f},{e:.4f}"
    hw = "|".join(sorted(MAJOR | MINOR | FOOT_ONLY))
    query = (
        f'[out:json][timeout:170];'
        f'(way["highway"~"^({hw})$"]({b});way["waterway"~"^(river|stream|canal)$"]({b}););out body;>;out skel qt;'
        f'node["place"~"^(town|village|suburb|hamlet)$"]({b});out body;'
    )
    req = urllib.request.Request(OVERPASS, data=urllib.parse.urlencode({"data": query}).encode(),
                                 headers={"User-Agent": "geosiga-map-build/0.1"})
    logger.info("Querying Overpass for bbox %s", b)
    for attempt in range(3):
        try:
            with urllib.request.urlopen(req, timeout=180) as res:
                raw = res.read()
            break
        except (urllib.error.URLError, TimeoutError) as err:  # busy public server: wait, then at most two more tries
            logger.warning("Overpass: %s", err)
            if attempt == 2:
                raise
            time.sleep(20)
    if cache:
        cache.write_bytes(raw)
    return json.loads(raw)


def e5(x: float) -> int:
    return round(x * 1e5)


def dist_m(a: tuple[float, float], b: tuple[float, float]) -> float:
    lat1, lng1, lat2, lng2 = map(math.radians, (*a, *b))
    h = math.sin((lat2 - lat1) / 2) ** 2 + math.cos(lat1) * math.cos(lat2) * math.sin((lng2 - lng1) / 2) ** 2
    return 6371000 * 2 * math.asin(min(1.0, math.sqrt(h)))


def build(osm: dict, box: Box) -> tuple[bytes, bytes, tuple[int, int, int]]:
    s, w, n, e = box
    nodes = {el["id"]: (el["lat"], el["lon"]) for el in osm["elements"] if el["type"] == "node" and "lat" in el}
    inside = {i for i, (lat, lng) in nodes.items() if s <= lat <= n and w <= lng <= e}
    roads = {"major": [], "minor": [], "path": []}
    water, places = [], []
    gid: dict[int, int] = {}
    gnodes: list[int] = []
    edges: list[int] = []

    def graph_node(osm_id: int) -> int:
        if osm_id not in gid:
            gid[osm_id] = len(gnodes) // 2
            lat, lng = nodes[osm_id]
            gnodes.extend((e5(lat), e5(lng)))
        return gid[osm_id]

    for el in osm["elements"]:
        tags = el.get("tags", {})
        if el["type"] == "node" and "place" in tags and tags.get("name") and el["id"] in inside:
            rank = {"town": 3, "suburb": 2, "village": 2, "hamlet": 1}.get(tags["place"], 1)
            places.append([tags["name"], e5(el["lat"]), e5(el["lon"]), rank])
            continue
        if el["type"] != "way":
            continue
        ids = [i for i in el.get("nodes", []) if i in nodes]
        if len(ids) < 2 or not any(i in inside for i in ids) or tags.get("service") in SKIP_SERVICE:
            continue
        line = [v for i in ids for v in (e5(nodes[i][1]), e5(nodes[i][0]))]  # lng, lat pairs
        if "waterway" in tags:
            water.append(line)
            continue
        hwy = tags.get("highway")
        roads["major" if hwy in MAJOR else "path" if hwy in FOOT_ONLY else "minor"].append(line)

        foot = hwy not in NO_FOOT and tags.get("foot") != "no" and tags.get("access") not in ("no", "private")
        motor = hwy not in FOOT_ONLY and tags.get("motor_vehicle") != "no" and tags.get("access") not in ("no", "private")
        oneway = tags.get("oneway") in ("yes", "1", "true") or tags.get("junction") == "roundabout"
        for a, b in zip(ids, ids[1:]):
            flags = (1 if foot else 0) | (2 if motor else 0) | (4 if motor and not oneway else 0)
            if flags:  # bit0 walk both ways, bit1 motor a->b, bit2 motor b->a
                edges.extend((graph_node(a), graph_node(b), round(dist_m(nodes[a], nodes[b])), flags))

    base = bytearray(b"GSB1")
    for layer in (roads["major"], roads["minor"], roads["path"], water):
        base += struct.pack("<I", len(layer))
        for line in layer:
            base += struct.pack(f"<I{len(line)}i", len(line) // 2, *line)
    base += struct.pack("<I", len(places))
    for name, lat, lng, rank in places:
        raw = name.encode("utf-8")[:255]
        base += struct.pack("<iiBB", lat, lng, rank, len(raw)) + raw

    graph = bytearray(b"GSG1") + struct.pack("<II", len(gnodes) // 2, len(edges) // 4)
    graph += struct.pack(f"<{len(gnodes)}i", *gnodes)
    for i in range(0, len(edges), 4):
        a, b, d, f = edges[i:i + 4]
        graph += struct.pack("<iiHBx", a, b, min(d, 65535), f)
    return bytes(base), bytes(graph), (len(gnodes) // 2, len(edges) // 4, len(places))


def main() -> int:
    logging.basicConfig(level=logging.INFO, format="%(message)s")
    ap = argparse.ArgumentParser()
    ap.add_argument("--cache", type=Path, default=Path(tempfile.gettempdir()) / "geosiga-magelang-overpass.json")
    ap.add_argument("--box", help="south,west,north,east: build base.bin and graph.bin for this box into --out (server, BE-17)")
    ap.add_argument("--out", type=Path, default=OUT)
    args = ap.parse_args()

    if args.box:
        s, w, n, e = map(float, args.box.split(","))
        base, graph, counts = build(fetch((s, w, n, e)), (s, w, n, e))
        if not counts[1]:
            logger.error("No roads in %s", args.box)
            return 1
        (args.out / "base.bin").write_bytes(base)
        (args.out / "graph.bin").write_bytes(graph)
        return 0

    base, graph, (n_nodes, n_edges, n_places) = build(fetch(bbox(QUERY_MARGIN_DEG), args.cache), bbox())
    OUT.mkdir(parents=True, exist_ok=True)
    for old in OUT.glob("magelang_*.json"):
        old.unlink()
    for name, data in (("magelang_base.bin", base), ("magelang_graph.bin", graph)):
        path = OUT / name
        path.write_bytes(data)
        logger.info("%s: %.1f MB", path.relative_to(ROOT), len(data) / 1e6)
    logger.info("graph: %d nodes, %d edges; places: %d", n_nodes, n_edges, n_places)
    return 0


if __name__ == "__main__":
    sys.exit(main())
