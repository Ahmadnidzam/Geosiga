import 'package:shared_preferences/shared_preferences.dart';

/// Consent state kept on the device. The device token is stored in
/// app-private storage (excluded from Android backup via allowBackup=false)
/// and only ever sent to the GEOSIGA server.
class DeviceSession {
  DeviceSession(this._prefs);

  static const policyVersion = '2026-12-13b';

  final SharedPreferences _prefs;

  static Future<DeviceSession> load() async =>
      DeviceSession(await SharedPreferences.getInstance());

  String? get token => _prefs.getString('device_token');

  /// null: not asked yet; 'granted' after consent. A new policy version asks again.
  String? get choice => _prefs.getString('consent_policy') == policyVersion
      ? _prefs.getString('consent_choice')
      : null;

  bool get consentPemda => _prefs.getBool('consent_pemda') ?? false;
  bool get phoneVerified => _prefs.getBool('phone_verified') ?? false;

  Future<void> grant(String token, {required bool pemda}) async {
    await _prefs.setString('device_token', token);
    await _prefs.setBool('consent_pemda', pemda);
    await _setChoice('granted');
  }

  /// Last known point, rounded to ~1 km, used only to ask the server which
  /// alerts concern this device (in-app fallback).
  String? get alertsQuery {
    final lat = _prefs.getDouble('point_lat');
    final lng = _prefs.getDouble('point_lng');
    if (choice == 'granted' && lat != null && lng != null) {
      return 'lat=${lat.toStringAsFixed(2)}&lng=${lng.toStringAsFixed(2)}';
    }
    return null;
  }

  Future<void> rememberPoint(double lat, double lng) async {
    await _prefs.setDouble('point_lat', lat);
    await _prefs.setDouble('point_lng', lng);
    await _prefs.setString('point_at', DateTime.now().toIso8601String());
  }

  /// When the phone last reported its position.
  String? get pointAt => _prefs.getString('point_at');

  Future<void> update({bool? consentPemda, bool? phoneVerified}) async {
    if (consentPemda != null) {
      await _prefs.setBool('consent_pemda', consentPemda);
    }
    if (phoneVerified != null) {
      await _prefs.setBool('phone_verified', phoneVerified);
    }
  }

  /// After withdrawing everything: forget the token and ask again next time.
  Future<void> clear() async {
    for (final k in [
      'device_token',
      'consent_choice',
      'consent_policy',
      'consent_pemda',
      'phone_verified',
      'point_lat',
      'point_lng',
      'point_at',
    ]) {
      await _prefs.remove(k);
    }
  }

  Future<void> _setChoice(String c) async {
    await _prefs.setString('consent_choice', c);
    await _prefs.setString('consent_policy', policyVersion);
  }
}
