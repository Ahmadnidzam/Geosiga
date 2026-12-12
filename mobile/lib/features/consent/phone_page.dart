import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/device_session.dart';
import '../../core/geosiga_api.dart';
import '../../core/theme.dart';

/// Phone number for pemda, saved only after the SMS code is confirmed (BE-13).
/// The name was given at consent; this step may be skipped (MB-16).
class PhonePage extends StatelessWidget {
  const PhonePage({super.key, required this.api, required this.session});

  final GeosigaApi api;
  final DeviceSession session;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Nomor HP')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        PhoneForm(
          api: api,
          session: session,
          onVerified: () => Navigator.of(context).pop(true),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Lewati'),
        ),
      ],
    ),
  );
}

/// Number and SMS code fields, also used in place in Pengaturan → Privasi (UI-06).
class PhoneForm extends StatefulWidget {
  const PhoneForm({
    super.key,
    required this.api,
    required this.session,
    required this.onVerified,
  });

  final GeosigaApi api;
  final DeviceSession session;
  final VoidCallback onVerified;

  @override
  State<PhoneForm> createState() => _PhoneFormState();
}

class _PhoneFormState extends State<PhoneForm> {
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
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send() => _run(() async {
    final res = await widget.api.send(
      'POST',
      'devices/me/phone',
      token: widget.session.token,
      body: {'phone': _phone.text.trim()},
    );
    if (!mounted) return;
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
    if (mounted) widget.onVerified();
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _phone,
          enabled: !_codeSent,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumber],
          decoration: const InputDecoration(
            labelText: 'Nomor HP',
            helperMaxLines: 3,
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
      ],
    );
  }
}
