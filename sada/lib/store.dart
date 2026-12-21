import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:path_provider/path_provider.dart';

import 'package:file_selector/file_selector.dart';
import 'package:just_audio/just_audio.dart';

const labels = {
  'doorbell': 'جرس الباب',
  'knock': 'طرق الباب',
  'tap': 'مياه الصنبور',
  'cat': 'قطة',
  'dog': 'كلب',
  'cow': 'بقرة',
  'rain': 'المطر',
  'waves': 'الأمواج',
  'bird': 'عصفور',
  'clap': 'تصفيق',
  'steps': 'خطوات',
  'paper': 'ورق',
  'bike': 'جرس الدراجة',
  'car': 'سيارة',
  'train': 'قطار',
  'drum': 'طبلة',
  'piano': 'بيانو',
  'shaker': 'خشخيشة',
};
const demo = ['doorbell', 'knock', 'drum', 'piano', 'bike', 'shaker'];
const answers = ['استجاب', 'لم تظهر استجابة', 'غير مؤكد', 'محاولة غير صالحة'];
String title(String id) {
  if (demo.contains(id)) return labels[id]!;
  final base = id.split('.').first;
  final key = base.split('_').first.toLowerCase();
  return labels.containsKey(key)
      ? '${labels[key]} ${base.split('_').skip(1).join(' ')}'
      : base;
}

typedef Entry = Map<String, dynamic>;

class Stats {
  final counts = [0, 0, 0, 0];
  Stats(Iterable<Entry> rows) {
    for (final row in rows) {
      counts[row['answer'] as int]++;
    }
  }
  int get valid => counts[0] + counts[1];
  String get percent =>
      valid == 0 ? '—' : '${(100 * counts[0] / valid).round()}٪';
}

class Library {
  String _sessionKey = 'sessions';
  Library childLibrary(String id) {
    final child = Library()
      .._sessionKey = 'sessions_$id'
      ..state = state
      ..clips = clips;
    child.sounds
      ..clear()
      ..addAll(sounds);
    child.sessions.addAll(
      (jsonDecode(state.get(child._sessionKey) ?? '[]') as List).cast<Entry>(),
    );
    return child;
  }

  final sessions = <Entry>[];
  final sounds = [...demo];
  AudioPlayer? player;
  late LazyBox<Uint8List> clips;
  late Box<String> state;
  Future<void> load() async {
    if (!kIsWeb) Hive.init((await getApplicationSupportDirectory()).path);
    clips = await Hive.openLazyBox<Uint8List>('sada_audio');
    state = await Hive.openBox<String>('sada_history');
    sessions.addAll(
      (jsonDecode(state.get('sessions') ?? '[]') as List).cast<Entry>(),
    );
    sounds.addAll(clips.keys.cast<String>());
  }

  String url(String name, Uint8List bytes) {
    final mime = const {
      'wav': 'audio/wav',
      'mp3': 'audio/mpeg',
      'm4a': 'audio/mp4',
    }[name.split('.').last.toLowerCase()];
    return Uri.dataFromBytes(bytes, mimeType: mime!).toString();
  }

  Future<void> save(
    List<Entry> rows,
    String role, {
    String note = "",
    int? stage,
  }) async {
    final item = {
      'date': DateTime.now().toIso8601String(),
      'role': role,
      'note': note,
      'stage': ?stage,
      'rows': rows,
    };
    await state.put(_sessionKey, jsonEncode([item, ...sessions]));
    sessions.insert(0, item);
  }

  Future<bool> add(XFile x) async {
    if (!RegExp(
          r'^[^/\\]+\.(wav|mp3|m4a)$',
          caseSensitive: false,
        ).hasMatch(x.name) ||
        sounds.contains(x.name) ||
        await x.length() > 15000000) {
      return false;
    }
    final bytes = await x.readAsBytes();
    final check = AudioPlayer();
    try {
      final duration = await check
          .setUrl(url(x.name, bytes))
          .timeout(const Duration(seconds: 10));
      if (duration == null ||
          duration.inMilliseconds < 100 ||
          duration.inMilliseconds > 30000) {
        return false;
      }
      await clips.put(x.name, bytes);
      sounds.add(x.name);
      return true;
    } finally {
      await check.dispose();
    }
  }

  Future<void> play(String id) async {
    final p = player ??= AudioPlayer();
    if (demo.contains(id)) {
      await p.setAsset('assets/audio/$id.wav');
    } else {
      await p.setUrl(url(id, (await clips.get(id))!));
    }
    await p.play().timeout(const Duration(seconds: 35));
    if (p.processingState != ProcessingState.completed) {
      throw Exception('Interrupted');
    }
    await p.stop();
  }

  Future<void> stop() async {
    await player?.stop();
  }
}
