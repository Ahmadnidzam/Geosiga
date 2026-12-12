import 'package:flutter/material.dart';

import '../../core/geosiga_api.dart';
import '../../core/theme.dart';

/// Confirmation, busy state and error text shared by pages that change this
/// device's data on the server.
mixin ServerAction<T extends StatefulWidget> on State<T> {
  bool busy = false;
  String? error;

  Future<bool> confirm(String title, String body, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              style: TextButton.styleFrom(foregroundColor: Palette.danger),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> run(Future<void> Function() action) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } on ApiError catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget errorText() => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(
        error!,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: Palette.danger,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}
