import 'dart:convert';
import 'dart:typed_data';

import 'package:hive_ce/hive_ce.dart';
import 'package:http/http.dart' as http;

import 'store.dart';
import 'clinic_data.dart';

class Account {
  static const server = String.fromEnvironment(
    'SADA_SERVER',
    defaultValue: 'http://127.0.0.1:8789',
  );
  String token = '', name = '';
  bool parent = false;
  Future<Entry> call(String action, [Entry data = const {}]) async {
    try {
      final res = await http
          .post(
            Uri.parse('$server/api/$action'),
            headers: {
              'Content-Type': 'application/json',
              if (token.isNotEmpty) 'Authorization': 'Bearer $token',
            },
            body: utf8.encode(jsonEncode(data)),
          )
          .timeout(const Duration(seconds: 12));
      final result = jsonDecode(utf8.decode(res.bodyBytes)) as Entry;
      if (res.statusCode != 200) throw result['error'] as String;
      return result;
    } on String {
      rethrow;
    } catch (_) {
      throw 'تعذّر الاتصال بخادم صدى المحلي. تأكد من تشغيل خدمة الحسابات.';
    }
  }

  Future<void> sign(String name, String password, String? role) async {
    final result = await call(role == null ? 'login' : 'register', {
      'name': name,
      'password': password,
      'role': role,
    });
    token = result['token'];
    this.name = result['name'];
    parent = result['role'] == 'parent';
  }

  Future<List<Entry>> list() async =>
      ((await call('list'))['children'] as List).cast<Entry>();
}

class ConnectedLibrary extends Library {
  final Account account;
  final String id;
  ConnectedLibrary(this.account, Entry profile) : id = profile['id'] {
    sessions.addAll((profile['sessions'] as List).cast<Entry>());
  }
  @override
  Future<void> load() async {
    clips = await Hive.openLazyBox<Uint8List>('audio_$id');
    sounds.addAll(clips.keys.cast<String>());
  }

  @override
  Future<void> save(
    List<Entry> rows,
    String role, {
    String note = '',
    int? stage,
  }) async {
    final result = await account.call('save', {
      'id': id,
      'rows': rows,
      'note': note,
      'stage': stage,
    });
    sessions.insert(0, result['session']);
  }
}

class ConnectedFile extends CaseFile {
  final Account account;
  ConnectedFile(this.account, Entry item)
    : super(item['id'], ConnectedLibrary(account, item), item);
  @override
  Future<void> update(Entry fields) async {
    await account.call('plan', {
      'id': id,
      if (fields.containsKey('notes'))
        'note': fields['notes'][0]['body']
      else
        ...fields,
    });
    data = {...data, ...fields};
  }
}

class LinkedCases extends Caseload {
  final Account account;
  LinkedCases(super.root, this.account);
  @override
  Future<void> load() async {
    final result = await account.list();
    for (final f in files) {
      await f.lib.player?.dispose();
    }
    files
      ..clear()
      ..addAll(result.map((e) => ConnectedFile(account, e)));
  }
}
