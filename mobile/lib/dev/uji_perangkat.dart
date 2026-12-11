import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// One test channel per alert tier. Texts are clearly marked as tests so
/// nothing here can be mistaken for an official warning.
class _Tingkat {
  const _Tingkat(
    this.level,
    this.nama,
    this.importance,
    this.pola, {
    this.darurat = false,
  });

  final int level;
  final String nama;
  final Importance importance;
  final List<int> pola; // vibration: wait, buzz, wait, buzz ... (ms)
  final bool darurat;
}

const _tingkat = [
  _Tingkat(1, 'Informasi', Importance.low, [0, 200]),
  _Tingkat(2, 'Perhatian', Importance.defaultImportance, [0, 300, 200, 300]),
  _Tingkat(3, 'Bersiap', Importance.high, [0, 600, 300, 600, 300, 600]),
  // Pattern totals 4000 ms, the length of geosiga_level4.wav, so vibration ends with the siren.
  _Tingkat(4, 'Darurat', Importance.max, [
    0,
    1000,
    300,
    1000,
    300,
    1400,
  ], darurat: true),
];

const _alarmVolume = MethodChannel('geosiga/alarm_volume');

/// Emergency alerts re-appear until acknowledged, at most this many times.
const _maksTampil = 3;
const _jedaUlang = Duration(seconds: 30);

class UjiPerangkatPage extends StatefulWidget {
  const UjiPerangkatPage({super.key});

  @override
  State<UjiPerangkatPage> createState() => _UjiPerangkatPageState();
}

class _UjiPerangkatPageState extends State<UjiPerangkatPage> {
  final _notif = FlutterLocalNotificationsPlugin();
  final _tts = FlutterTts();
  final _log = <String>[];

  Timer? _ulang;
  int? _volumeSemula;

  bool get _daruratAktif => _volumeSemula != null;

  void _catat(String s) => setState(() => _log.insert(0, s));

  @override
  void initState() {
    super.initState();
    _siapkan();
  }

  @override
  void dispose() {
    _akhiriDarurat('halaman ditutup');
    super.dispose();
  }

  Future<void> _siapkan() async {
    await _notif.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_notification'),
      ),
      onDidReceiveNotificationResponse: (r) =>
          _catat('Notifikasi dibuka: ${r.payload}'),
    );
    final android = _notif
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    _catat(
      'Izin notifikasi: ${await android?.requestNotificationsPermission()}',
    );
    _catat(
      'Izin layar penuh: ${await android?.requestFullScreenIntentPermission()}',
    );

    _catat('Mesin TTS: ${await _tts.getDefaultEngine}');
    _catat('Bahasa id-ID tersedia: ${await _tts.isLanguageAvailable('id-ID')}');
  }

  Future<void> _kirim(_Tingkat t, {String keterangan = ''}) async {
    await _notif.show(
      id: t.level,
      title: 'UJI GEOSIGA · Level ${t.level} ${t.nama}$keterangan',
      body: 'Ini uji notifikasi, bukan peringatan sungguhan.',
      payload: 'level-${t.level}',
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          // Android fixes a channel's sound and vibration at creation; bump the suffix to change them.
          'uji_level_${t.level}_v3',
          'Uji level ${t.level} ${t.nama}',
          importance: t.importance,
          priority: t.darurat ? Priority.max : Priority.defaultPriority,
          playSound: true,
          sound: RawResourceAndroidNotificationSound('geosiga_level${t.level}'),
          // Level 4 plays on the alarm stream, so it is heard even when ringer volume is low.
          audioAttributesUsage: t.darurat
              ? AudioAttributesUsage.alarm
              : AudioAttributesUsage.notification,
          enableVibration: true,
          vibrationPattern: Int64List.fromList(t.pola),
          fullScreenIntent: t.darurat,
          category: t.darurat ? AndroidNotificationCategory.alarm : null,
        ),
      ),
    );
    _catat('Level ${t.level} terkirim$keterangan');
  }

  Future<void> _mulaiDarurat({Duration tunda = Duration.zero}) async {
    await _akhiriDarurat('diganti peringatan baru');
    if (tunda > Duration.zero) {
      _catat(
        'Level 4 dikirim ${tunda.inSeconds} detik lagi; kunci layar sekarang.',
      );
      await Future<void>.delayed(tunda);
    }
    final semula = await _alarmVolume.invokeMethod<int>('maximize');
    setState(() => _volumeSemula = semula);
    _catat('Volume alarm dinaikkan ke maksimum (semula $semula)');
    await _tampilDarurat(1);
  }

  // shortcut: Dart timer only runs while the app process lives; real alerts (MB-04)
  // need a native scheduler so repeats survive the app being killed.
  Future<void> _tampilDarurat(int ke) async {
    if (!_daruratAktif) return;
    await _kirim(_tingkat.last, keterangan: ' ($ke/$_maksTampil)');
    _ulang = ke < _maksTampil
        ? Timer(_jedaUlang, () => _tampilDarurat(ke + 1))
        // Restore volume once the last siren (4 s) has finished.
        : Timer(
            const Duration(seconds: 5),
            () => _akhiriDarurat('sudah $_maksTampil kali tampil'),
          );
  }

  Future<void> _akhiriDarurat(String alasan) async {
    _ulang?.cancel();
    _ulang = null;
    final semula = _volumeSemula;
    if (semula == null) return;
    _volumeSemula = null;
    await _alarmVolume.invokeMethod('restore', semula);
    if (mounted) {
      _catat('Darurat selesai ($alasan); volume alarm kembali ke $semula');
    }
  }

  Future<void> _bicara() async {
    await _tts.setLanguage('id-ID');
    await _tts.setSpeechRate(0.45);
    await _tts.speak(
      'Ini uji suara GEOSIGA, bukan peringatan sungguhan. '
      'Langkah satu: siapkan tas siaga. Langkah dua: ikuti arahan petugas menuju titik kumpul. '
      'Sumber resmi: MAGMA Indonesia, PVMBG.',
    );
    _catat('TTS dibacakan');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Uji perangkat (U-03, U-04)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_daruratAktif)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.red.shade800,
                  minimumSize: const Size.fromHeight(64),
                ),
                onPressed: () => _akhiriDarurat('pengguna sudah melihat'),
                icon: const Icon(Icons.check_circle),
                label: const Text('Saya sudah melihat (hentikan pengulangan)'),
              ),
            ),
          FilledButton.icon(
            onPressed: _bicara,
            icon: const Icon(Icons.record_voice_over),
            label: const Text('U-04: Uji suara Indonesia'),
          ),
          const Divider(height: 32),
          for (final t in _tingkat)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: OutlinedButton(
                onPressed: () => t.darurat ? _mulaiDarurat() : _kirim(t),
                child: Text('U-03: Notifikasi level ${t.level} ${t.nama}'),
              ),
            ),
          FilledButton.tonal(
            onPressed: () => _mulaiDarurat(tunda: const Duration(seconds: 10)),
            child: const Text(
              'U-03: Level 4 layar penuh (kunci layar, 10 detik)',
            ),
          ),
          const Divider(height: 32),
          for (final l in _log) Text(l),
        ],
      ),
    );
  }
}
