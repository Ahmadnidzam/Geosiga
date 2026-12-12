import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:llama_flutter_android/llama_flutter_android.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'assistant.dart';

/// Qwen3.5-2B Q4_0 on llama.cpp (KEPUTUSAN 10 Des 2026), Apache-2.0,
/// © Qwen team; GGUF by unsloth. Pinned revision and checksum so the phone
/// only ever loads this exact file.
class OfflineModel {
  OfflineModel._();

  static final instance = OfflineModel._();

  static const fileName = 'Qwen3.5-2B-Q4_0.gguf';
  static const sizeBytes = 1214873856;
  static const sha256Hex =
      'cd70221bebaee0503e0f6717e174250cd7825aa88438b3aabec9ad55731d9bb1';
  static const url = String.fromEnvironment(
    'GEOSIGA_MODEL_URL',
    defaultValue:
        'https://huggingface.co/unsloth/Qwen3.5-2B-GGUF/resolve/f6d5376be1edb4d416d56da11e5397a961aca8ae/$fileName',
  );

  /// Peak memory measured at ~2.5 GB on a 7.5 GB phone; below 6 GB total the
  /// rule-based assistant is used instead (PRD: low-memory fallback).
  static const minTotalRam = 6 * 1024 * 1024 * 1024;

  /// The 1,2 GB model is only offered in release builds, or in debug with
  /// `--dart-define=GEOSIGA_AI_LURING=true`, so day-to-day development never
  /// downloads it; it is tested once in the final device check.
  static const enabled = bool.fromEnvironment(
    'GEOSIGA_AI_LURING',
    defaultValue: kReleaseMode,
  );

  /// Download progress 0..1 while a download runs, shown only in
  /// Pengaturan → AI offline (UI-06); null when idle.
  final progress = ValueNotifier<double?>(null);
  Future<void>? _job;

  LlamaController? _llama;

  Future<File> _file() async =>
      File('${(await getApplicationSupportDirectory()).path}/$fileName');

  Future<bool> get downloaded async => (await _file()).existsSync();

  /// Whether this phone has enough memory and a CPU with dotprod; false off
  /// Android. llama.cpp is compiled for dotprod (android/build.gradle.kts) and
  /// would crash on a CPU without it.
  Future<bool> get supported async {
    if (!enabled) return false;
    if (defaultTargetPlatform != TargetPlatform.android || kIsWeb) return false;
    try {
      final total = await const MethodChannel(
        'geosiga/memory',
      ).invokeMethod<int>('totalBytes');
      if ((total ?? 0) < minTotalRam) return false;
      return (await File('/proc/cpuinfo').readAsString()).contains('asimddp');
    } on Exception {
      // no channel (tests, other platforms) or platform error
      return false;
    }
  }

  /// Wi-Fi or another unmetered network; false when unknown.
  static Future<bool> get unmetered async {
    try {
      return await const MethodChannel(
            'geosiga/memory',
          ).invokeMethod<bool>('unmetered') ??
          false;
    } on Exception {
      return false;
    }
  }

  static const _removedKey = 'offline_ai_removed';

  /// Quiet start after the intro. Wi-Fi only: 1,2 GB of mobile data needs the
  /// user's tap on the settings page. Skipped once the user deleted the model.
  Future<void> autoDownload() async {
    if (!await supported || await downloaded || !await unmetered) return;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_removedKey) == true) return;
    try {
      await download();
    } on Exception catch (e) {
      // The settings page offers the download again.
      debugPrint('offline model download failed: $e');
    }
  }

  /// Starts the download, or joins the one already running.
  Future<void> download() => _job ??= _download().whenComplete(() {
    _job = null;
    progress.value = null;
  });

  /// Downloads to a .part file, checks SHA-256, then renames.
  Future<void> _download() async {
    progress.value = 0;
    final target = await _file();
    final part = File('${target.path}.part');
    final res = await http.Client().send(http.Request('GET', Uri.parse(url)));
    if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
    final sink = part.openWrite();
    var got = 0;
    try {
      await for (final chunk in res.stream) {
        sink.add(chunk);
        got += chunk.length;
        progress.value = got / sizeBytes;
      }
    } finally {
      await sink.close();
    }
    final digest = await compute(_sha256, part.path);
    if (digest != sha256Hex) {
      await part.delete();
      throw const FormatException('Berkas model rusak (checksum tidak cocok)');
    }
    await part.rename(target.path);
  }

  Future<void> delete() async {
    await (await SharedPreferences.getInstance()).setBool(_removedKey, true);
    await _llama?.dispose();
    _llama = null;
    final f = await _file();
    if (f.existsSync()) await f.delete();
  }

  /// Ask the model only to pick an intent; the answer text then comes from
  /// [RuleAssistant], so the model can never add steps (draft §8, uji 10 Des).
  /// Returns null when the model is unavailable or answers outside the list.
  Future<AskIntent?> classify(String question) async {
    if (!await downloaded || !await supported) return null;
    try {
      if (_llama == null) {
        final llama = LlamaController();
        await llama.loadModel(
          modelPath: (await _file()).path,
          threads: 6,
          contextSize: 2048, // shared rules + question
        );
        _llama = llama; // only once loaded, so a failed load is retried
      }
      // Every question stands alone; the plugin otherwise keeps appending.
      await _llama!.clearContext();
      final out = StringBuffer();
      await for (final t in _llama!.generateChat(
        template: 'chatml',
        maxTokens: 8,
        temperature: 0,
        messages: [
          ChatMessage(
            role: 'system',
            content: '${await _rules()}\n\nTUGAS SAAT INI: $_system',
          ),
          ChatMessage(
            role: 'user',
            content: 'Pertanyaan: ${question.replaceAll('\n', ' ')}\nLabel:',
          ),
        ],
      )) {
        out.write(t);
      }
      return parseIntent(out.toString());
    } on Object catch (e) {
      debugPrint('offline model unavailable: $e');
      return null;
    }
  }

  /// Shared AI rules (BE-14), identical to the server copy.
  static Future<String> _rules() =>
      rootBundle.loadString('assets/ai/aturan-ai.md');

  static const _system =
      'Klasifikasikan pertanyaan warga tentang bencana ke SATU label: '
      'todo (apa yang harus dilakukan), where (ke mana pergi, titik kumpul, rute), status (status atau level terakhir), '
      'contacts (nomor atau kontak darurat), helpMessage (minta tolong, menulis pesan bantuan), '
      'prepare (persiapan sebelum bencana), unknown (bukan tentang bencana). Jawab hanya labelnya.\n'
      'Pertanyaan: harus lari ke arah mana\nLabel: where\n'
      'Pertanyaan: apakah gunungnya masih bahaya\nLabel: status\n'
      'Pertanyaan: kaki saya luka tidak bisa keluar\nLabel: helpMessage\n'
      'Pertanyaan: barang apa yang perlu dibawa\nLabel: prepare\n'
      'Pertanyaan: minta nomor petugas\nLabel: contacts\n'
      'Pertanyaan: tanah bergoyang kencang\nLabel: todo\n'
      'Pertanyaan: resep nasi goreng\nLabel: unknown';

  @visibleForTesting
  static AskIntent? parseIntent(String raw) {
    final word = raw
        .replaceAll(RegExp(r'<think>[\s\S]*?</think>'), '')
        .replaceFirst('Label:', '') // the prompt's examples make it echo this
        .trim()
        .split(RegExp(r'\W+'))
        .firstOrNull;
    return AskIntent.values
        .where((i) => i.name.toLowerCase() == word?.toLowerCase())
        .firstOrNull;
  }
}

Future<String> _sha256(String path) async =>
    (await sha256.bind(File(path).openRead()).first).toString();
