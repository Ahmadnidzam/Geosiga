import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// A server payload plus where it came from. [offline] means the server could
/// not be reached and [savedAt] is when this copy was stored on the device.
class Payload {
  const Payload(this.body, {required this.offline, required this.savedAt});

  final Map<String, dynamic> body;
  final bool offline;
  final DateTime savedAt;

  Map<String, dynamic> get meta =>
      (body['meta'] as Map<String, dynamic>?) ?? {};

  /// Never present cached or server-flagged stale data as current (Technical Provisions 8.4).
  bool get notCurrent => offline || meta['stale'] == true;
}

/// Talks only to the GEOSIGA server; the app never holds MAGMA credentials or tokens.
class GeosigaApi {
  GeosigaApi({http.Client? client, String? baseUrl, this.probe})
    : _client = client ?? http.Client(),
      _base =
          baseUrl ??
          const String.fromEnvironment(
            'GEOSIGA_API',
            defaultValue: 'http://10.0.2.2:8000',
          );

  /// Replaces the real internet check in tests.
  final Future<bool> Function()? probe;

  final http.Client _client;
  final String _base;

  /// Absolute URL of /api/[path], for links opened outside the app.
  String url(String path) => '$_base/api/$path';

  /// GET /api/[path]; on any failure fall back to the last stored copy.
  /// Alerts matched to a position share one copy, so someone who moves while
  /// offline keeps the last known alerts (marked not current).
  Future<Payload> load(String path) async {
    final prefs = await SharedPreferences.getInstance();
    final key = path.startsWith('alerts?lat=') ? 'alerts?near' : path;
    try {
      final res = await _client
          .get(Uri.parse('$_base/api/$path'))
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) {
        throw http.ClientException('HTTP ${res.statusCode}');
      }
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final now = DateTime.now();
      await prefs.setString('cache:$key', res.body);
      await prefs.setString('cache_at:$key', now.toIso8601String());
      return Payload(body, offline: false, savedAt: now);
    } on Exception {
      final raw = prefs.getString('cache:$key');
      final at = DateTime.tryParse(prefs.getString('cache_at:$key') ?? '');
      if (raw == null || at == null) rethrow;
      return Payload(
        jsonDecode(raw) as Map<String, dynamic>,
        offline: true,
        savedAt: at,
      );
    }
  }

  /// Whether this phone has internet, asked after a failed call: a name that
  /// resolves means the trouble is on the server's side.
  Future<bool> online() async {
    if (probe != null) return probe!();
    try {
      final found = await InternetAddress.lookup(
        Uri.parse(_base).host,
      ).timeout(const Duration(seconds: 5));
      return found.isNotEmpty;
    } on Exception {
      return false;
    }
  }

  /// Raw bytes of /api/[path] (map tiles); throws on any failure.
  Future<List<int>> bytes(String path) async {
    final res = await _client
        .get(Uri.parse('$_base/api/$path'))
        .timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) {
      throw http.ClientException('HTTP ${res.statusCode}');
    }
    return res.bodyBytes;
  }

  /// Write call to /api/[path] with the device token. Returns the decoded
  /// body (empty for 204). Throws [ApiError] with the server's message.
  Future<Map<String, dynamic>> send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    final req = http.Request(method, Uri.parse('$_base/api/$path'))
      ..headers.addAll({
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      });
    if (body != null) req.body = jsonEncode(body);
    final http.Response res;
    try {
      res = await http.Response.fromStream(
        await _client.send(req).timeout(const Duration(seconds: 20)),
      );
    } on Exception {
      throw const ApiError(
        'Tidak bisa terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    }
    final data = res.body.isEmpty
        ? <String, dynamic>{}
        : (jsonDecode(res.body) as Map<String, dynamic>);
    if (res.statusCode >= 200 && res.statusCode < 300) return data;
    final errors = (data['errors'] as Map<String, dynamic>?) ?? {};
    final first = errors.values.isNotEmpty
        ? (errors.values.first as List).first
        : null;
    throw ApiError(
      '${first ?? data['message'] ?? 'Permintaan gagal (HTTP ${res.statusCode}).'}',
      status: res.statusCode,
    );
  }
}

class ApiError implements Exception {
  const ApiError(this.message, {this.status});

  final String message;
  final int? status;

  @override
  String toString() => message;
}
