import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/device_session.dart';
import '../../core/geosiga_api.dart';
import '../../core/theme.dart';

/// Name and phone for pemda, saved only after the SMS code is confirmed (BE-13).
class PhonePage extends StatefulWidget {
  const PhonePage({super.key, required this.api, required this.session});

  final GeosigaApi api;
  final DeviceSession session;

  @override
  State<PhonePage> createState() => _PhonePageState();
}

class _PhonePageState extends State<PhonePage> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _code = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;
  String? _error;
  String? _info;

  /// Seconds before another SMS may be requested; the server also caps sends per hour.
  static const _resendDelay = 60;
  int _wait = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _name.dispose();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on ApiError catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send() => _run(() async {
    final res = await widget.api.send(
      'POST',
      'devices/me/phone',
      token: widget.session.token,
      body: {'name': _name.text.trim(), 'phone': _phone.text.trim()},
    );
    setState(() {
      _codeSent = true;
      _info = '${res['message']}';
      _wait = _resendDelay;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _wait <= 1) t.cancel();
      if (mounted) setState(() => _wait--);
    });
  });

  void _changeNumber() {
    _timer?.cancel();
    _code.clear();
    setState(() {
      _codeSent = false;
      _info = null;
      _error = null;
      _wait = 0;
    });
  }

  Future<void> _verify() => _run(() async {
    await widget.api.send(
      'POST',
      'devices/me/phone/verify',
      token: widget.session.token,
      body: {'code': _code.text.trim()},
    );
    await widget.session.update(phoneVerified: true);
    if (mounted) Navigator.of(context).pop(true);
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Nama dan nomor HP')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Data ini hanya terlihat oleh pemda/BPBD tempat Anda berada, saat wilayah Anda terdampak.',
            style: t.bodyLarge,
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _name,
            enabled: !_codeSent,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.name],
            decoration: const InputDecoration(labelText: 'Nama'),
            style: t.bodyLarge,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _phone,
            enabled: !_codeSent,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            decoration: const InputDecoration(
              labelText: 'Nomor HP',
              helperText:
                  'Contoh 0812xxxxxxx. Kode verifikasi dikirim lewat SMS.',
            ),
            style: t.bodyLarge,
          ),
          if (_codeSent) ...[
            const SizedBox(height: 16),
            if (_info != null) Text(_info!, style: t.bodyLarge),
            const SizedBox(height: 12),
            TextField(
              controller: _code,
              keyboardType: TextInputType.number,
              maxLength: 6,
              autofillHints: const [AutofillHints.oneTimeCode],
              decoration: const InputDecoration(
                labelText: 'Kode 6 digit',
                helperText: 'Berlaku 5 menit.',
              ),
              style: t.headlineMedium?.copyWith(letterSpacing: 8),
            ),
          ],
          if (_error != null)
            Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  _error!,
                  style: t.bodyLarge?.copyWith(
                    color: Palette.danger,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : (_codeSent ? _verify : _send),
            child: Text(_codeSent ? 'Verifikasi' : 'Kirim kode SMS'),
          ),
          if (_codeSent) ...[
            TextButton(
              onPressed: _busy || _wait > 0 ? null : _send,
              child: Text(
                _wait > 0
                    ? 'Kirim ulang kode ($_wait detik)'
                    : 'Kirim ulang kode',
              ),
            ),
            TextButton(
              onPressed: _busy ? null : _changeNumber,
              child: const Text('Ubah nomor'),
            ),
          ],
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Lewati, isi nanti di menu Privasi'),
          ),
        ],
      ),
    );
  }
}
