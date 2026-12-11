import 'package:flutter/material.dart';
import 'package:geosiga_map/geosiga_map.dart';

import '../../core/evac_package.dart';
import '../../core/location.dart';
import '../../core/map_assets.dart';
import 'route_page.dart';

/// Peta tab and "Peta Risiko" shortcut (UI-02): the evacuation map (MB-14)
/// around the user's position, with PVMBG zones exactly as published.
class EvacMapPage extends StatefulWidget {
  const EvacMapPage({super.key});

  @override
  State<EvacMapPage> createState() => _EvacMapPageState();
}

class _EvacMapPageState extends State<EvacMapPage> {
  EvacPackage? _package;
  MapAssets? _map;
  LatLng? _me;
  String? _problem;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_problem != null) setState(() => _problem = null);
    try {
      final package = await EvacPackage.load();
      final map = await MapAssets.load();
      final pos = await currentPosition();
      if (!mounted) return;
      setState(() {
        _package = package;
        _map = map;
        _me = pos == null ? null : LatLng(pos.latitude, pos.longitude);
        if (pos == null) {
          _problem =
              'Lokasi Anda belum didapat. Nyalakan GPS dan izinkan lokasi untuk melihat peta dan rute.';
        }
      });
    } on Object {
      if (mounted) setState(() => _problem = 'Peta luring gagal dimuat.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final package = _package, map = _map, me = _me;
    if (package != null && map != null && me != null) {
      return RoutePage(package: package, map: map, me: me);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Peta Risiko')),
      body: Center(
        child: _problem == null
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _problem!,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
