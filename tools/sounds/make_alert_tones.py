"""Generate GEOSIGA alert tones (original, no third-party audio).

Usage: python tools/sounds/make_alert_tones.py mobile/android/app/src/main/res/raw
"""
import math
import struct
import sys
import wave
from pathlib import Path

RATE = 22050


def tone(freq: float, ms: int, vol: float) -> list[float]:
    n = int(RATE * ms / 1000)
    fade = min(n // 2, int(RATE * 0.01))  # 10 ms fade avoids clicks
    out = []
    for i in range(n):
        env = min(1.0, i / fade, (n - i) / fade) if fade else 1.0
        out.append(vol * env * math.sin(2 * math.pi * freq * i / RATE))
    return out


def gap(ms: int) -> list[float]:
    return [0.0] * int(RATE * ms / 1000)


def siren(seconds: float, low: float, high: float, period: float, vol: float) -> list[float]:
    out, phase = [], 0.0
    for i in range(int(RATE * seconds)):
        t = i / RATE
        freq = low + (high - low) * (0.5 - 0.5 * math.cos(2 * math.pi * t / period))
        phase += 2 * math.pi * freq / RATE
        out.append(vol * math.sin(phase))
    return out


TONES = {
    "geosiga_level1": tone(660, 250, 0.35),
    "geosiga_level2": tone(660, 200, 0.5) + gap(120) + tone(660, 200, 0.5),
    "geosiga_level3": (tone(880, 150, 0.7) + gap(80)) * 3,
    "geosiga_level4": siren(4.0, 650, 1300, 1.0, 0.9),
}


def main() -> None:
    out_dir = Path(sys.argv[1])
    out_dir.mkdir(parents=True, exist_ok=True)
    for name, samples in TONES.items():
        assert samples and max(abs(s) for s in samples) <= 1.0, name
        with wave.open(str(out_dir / f"{name}.wav"), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(b"".join(struct.pack("<h", int(s * 32767)) for s in samples))
        print(name, f"{len(samples) / RATE:.2f}s")


if __name__ == "__main__":
    main()
