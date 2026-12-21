import 'dart:convert';

import 'store.dart';

DateTime day(DateTime t) => DateTime(t.year, t.month, t.day);
DateTime get today => day(DateTime.now());
DateTime offset(int days) =>
    DateTime(today.year, today.month, today.day + days);
String shortDate(DateTime d) => '${d.day}/${d.month}/${d.year}';
List<Entry> period(List<Entry> sessions, int days) => sessions
    .where(
      (s) => days == 0 || !DateTime.parse(s['date']).isBefore(offset(1 - days)),
    )
    .toList();

class CaseFile {
  final String id;
  final Library lib;
  Entry data;
  CaseFile(this.id, this.lib, this.data);
  String get name => data['name'];
  int get age => data['age'];
  bool get sample => data['sample'] == true;
  int get goal => data['goal'] ?? 3;
  List<String> get plan =>
      (data['plan'] as List? ?? demo.take(3).toList()).cast<String>();
  DateTime? get review => DateTime.tryParse(data['review'] ?? '');
  List<Entry> get history => lib.sessions;
  List<Entry> get notes => (data['notes'] as List? ?? []).cast<Entry>();
  bool get due => review != null && !review!.isAfter(today);
  int get weekly => period(history, 7).length;
  Future<void> update(Entry fields) async {
    final next = {...data, ...fields};
    await lib.state.put('file_$id', jsonEncode(next));
    data = next;
  }
}

class Caseload {
  final Library root;
  final files = <CaseFile>[];
  Caseload(this.root);
  Future<void> load() async {
    final box = root.state;
    if (!box.containsKey('file_adam')) {
      await box.put('file_adam', jsonEncode({'name': 'آدم', 'age': 4}));
    }
    if (!box.containsKey('demo_initialized')) {
      final batch = <String, String>{};
      const examples = [
        ('ليلى', 3, 0, 4, [0, 1, 2, 4, 6, 9]),
        ('يوسف', 5, -1, 3, [2, 5, 8, 10]),
        ('نور', 4, 3, 3, [1, 3, 4, 8, 11]),
        ('سليم', 3, 5, 2, [8, 12]),
      ];
      for (final (j, item) in examples.indexed) {
        final id = 'demo$j';
        if (box.containsKey('file_$id')) continue;
        final schedule = [
          for (int k = 0; k < 4; k++) demo[(k + j) % demo.length],
        ];
        batch['file_$id'] = jsonEncode({
          'name': item.$1,
          'age': item.$2,
          'review': offset(item.$3).toIso8601String(),
          'goal': item.$4,
          'sample': true,
          'plan': schedule,
        });
        batch['sessions_$id'] = jsonEncode([
          for (final (i, d) in item.$5.indexed)
            {
              'date': offset(-d).toIso8601String(),
              'role': i.isEven ? 'ولي الأمر' : 'الأخصائي',
              'sample': true,
              'note': i == 0
                  ? [
                      'سجّل المرافق محاولة غير مؤكدة.',
                      'نراجع سجل الجلسات في الموعد القادم.',
                      'طلبت الأسرة مراجعة اختيار الأصوات.',
                      'لم تُسجّل جلسة هذا الأسبوع.',
                    ][j]
                  : '',
              'rows': [
                for (int k = 0; k < 4; k++)
                  {
                    'id': schedule[k],
                    'answer': [
                      0,
                      0,
                      2,
                      0,
                      1,
                      0,
                      1,
                      3,
                      0,
                      0,
                      1,
                      0,
                    ][(i * 3 + k + j * 2) % 12],
                  },
              ],
            },
        ]);
      }
      batch['demo_initialized'] = '1';
      await box.putAll(batch);
    }
    files.clear();
    for (final key in box.keys.cast<String>().where(
      (k) => k.startsWith('file_'),
    )) {
      final id = key.substring(5);
      files.add(
        CaseFile(
          id,
          id == 'adam' ? root : root.childLibrary(id),
          jsonDecode(box.get(key)!),
        ),
      );
    }
    files.sort((a, b) => a.id.compareTo(b.id));
  }

  Future<CaseFile> add(String name, int age) async {
    final id = 'local${DateTime.now().microsecondsSinceEpoch}';
    final f = CaseFile(id, root.childLibrary(id), {'name': name, 'age': age});
    await f.update({});
    files.add(f);
    return f;
  }
}
