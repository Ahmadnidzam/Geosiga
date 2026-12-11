import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [url] outside the app; tells the user when it cannot.
Future<void> openLink(BuildContext context, String url) async {
  final messenger = ScaffoldMessenger.of(context);
  final ok = await launchUrl(
    Uri.parse(url),
    mode: LaunchMode.externalApplication,
  ).catchError((Object _) => false);
  if (!ok) {
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Tautan tidak bisa dibuka. Periksa koneksi.'),
      ),
    );
  }
}
