import 'package:flutter/material.dart';

import '../../core/device_session.dart';
import '../../core/geosiga_api.dart';
import '../../core/location.dart';
import '../../core/theme.dart';
import '../privacy/policy_page.dart';
import 'phone_page.dart';

/// First-open consent (MB-12, MB-16, UU PDP Pasal 20-25): location is
/// required; sharing with pemda is optional and comes with a name. The phone
/// number comes next and may be skipped.
class ConsentPage extends StatefulWidget {
  const ConsentPage({
    super.key,
    required this.api,
    required this.session,
    required this.onDone,
  });

  final GeosigaApi api;
  final DeviceSession session;
  final VoidCallback onDone;

  @override
  State<ConsentPage> createState() => _ConsentPageState();
}

class _ConsentPageState extends State<ConsentPage> {
  bool _alerts = false;
  bool _pemda = false;
  bool _adult = false;
  final _name = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _ready =>
      _alerts && _adult && (!_pemda || _name.text.trim().isNotEmpty);

  Future<void> _agree() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final pos = await currentPosition();
      final res = await widget.api.send(
        'POST',
        'devices',
        body: {
          'consent_alerts': true,
          'adult_confirmed': true,
          'consent_pemda': _pemda,
          if (_pemda) 'name': _name.text.trim(),
          'policy_version': DeviceSession.policyVersion,
          if (pos != null) 'latitude': pos.latitude,
          if (pos != null) 'longitude': pos.longitude,
        },
      );
      await widget.session.grant(res['device_token'] as String, pemda: _pemda);
      if (!mounted) return;
      if (_pemda) {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => PhonePage(api: widget.api, session: widget.session),
          ),
        );
      }
      widget.onDone();
    } on ApiError catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              color: Palette.brand,
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          'assets/brand/logo-geosiga.png',
                          width: 44,
                          height: 44,
                          excludeFromSemantics: true,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'GEOSIGA',
                        style: t.headlineMedium?.copyWith(
                          color: Palette.onBrand,
                          letterSpacing: 3,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Pendamping warga saat bencana geologi.',
                    style: t.bodyLarge?.copyWith(color: Palette.onBrand),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Choice(
                    value: _alerts,
                    onChanged: (v) => setState(() => _alerts = v),
                    title: 'Peringatan di sekitar saya',
                    body:
                        'Saya setuju lokasi GPS terakhir, token notifikasi, dan permintaan bantuan saya diproses untuk menentukan peringatan yang dikirim ke HP ini.',
                  ),
                  _Choice(
                    value: _pemda,
                    onChanged: (v) => setState(() => _pemda = v),
                    title:
                        'Bagikan nama dan nomor HP ke pemda/BPBD setempat (opsional)',
                    body:
                        'Hanya pemda/BPBD tempat saya berada yang bisa melihat nama, nomor HP, dan lokasi saya, dan hanya saat wilayah saya terdampak. Setiap akses dicatat. Nomor HP diverifikasi lewat SMS.',
                  ),
                  _Choice(
                    value: _adult,
                    onChanged: (v) => setState(() => _adult = v),
                    title:
                        'Saya berusia 18 tahun ke atas, atau didampingi orang tua/wali yang menyetujui',
                  ),
                  if (_pemda) ...[
                    const SizedBox(height: 8),
                    TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.name],
                      maxLength: 100,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(labelText: 'Nama'),
                      style: t.bodyLarge,
                    ),
                  ],
                  Text(
                    'GEOSIGA bukan kanal peringatan resmi PVMBG maupun BMKG.',
                    style: t.bodyMedium,
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const PolicyPage(),
                        ),
                      ),
                      child: const Text('Baca kebijakan privasi lengkap'),
                    ),
                  ),
                  if (_error != null)
                    Semantics(
                      liveRegion: true,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          _error!,
                          style: t.bodyLarge?.copyWith(
                            color: Palette.danger,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  FilledButton(
                    onPressed: _ready && !_busy ? _agree : null,
                    child: _busy
                        ? const SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Setuju dan lanjut'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.value,
    required this.onChanged,
    required this.title,
    this.body,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: value ? Palette.accent : Palette.rule,
          width: value ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(4),
      ),
      child: CheckboxListTile(
        value: value,
        onChanged: onChanged == null ? null : (v) => onChanged!(v ?? false),
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
        title: Text(title, style: t.titleMedium),
        subtitle: body == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(body!, style: t.bodyMedium),
              ),
      ),
    );
  }
}
