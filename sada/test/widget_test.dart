import 'package:flutter_test/flutter_test.dart';
import 'package:sada/main.dart';
import 'package:sada/catalog.dart';
import 'package:sada/store.dart';

class MemoryLibrary extends Library {
  @override
  Future<void> play(String id) async {}
  @override
  Future<void> save(
    List<Entry> rows,
    String role, {
    String note = "",
    int? stage,
  }) async {
    sessions.add({
      'rows': rows,
      'role': role,
      'note': note,
      'stage': ?stage,
      'date': '2026-01-01T10:20:00',
    });
  }
}

void main() {
  test('catalog handles demo and imported files', () {
    expect(category('CAT_2.wav'), 1);
    expect(category('my.mp3'), 6);
    expect(category('piano'), 5);
    expect(labels.keys.map(category).toSet().length, 6);
  });
  test('Only confirmed observations count', () {
    expect(
      Stats([
        {'answer': 3},
        {'answer': 2},
      ]).percent,
      '—',
    );
    expect(
      Stats([
        for (final i in [0, 1, 0, 2, 3]) {'answer': i},
      ]).percent,
      '67٪',
    );
  });
  testWidgets('Session to report', (t) async {
    final lib = MemoryLibrary();
    await t.pumpWidget(Sada(lib));
    Future<void> press(String s) async {
      final target = find.text(s);
      await t.ensureVisible(target);
      await t.pumpAndSettle();
      await t.tap(target);
      await t.pumpAndSettle();
    }

    await press('ابدأ الجلسة');
    for (final ans in answers.take(3)) {
      await press('تشغيل الصوت');
      await press(ans);
    }
    await press('حفظ وعرض التقرير');
    expect(lib.sessions.length, 1);
    expect(find.text('تقرير الاستجابة'), findsOneWidget);
    expect(find.text('50٪'), findsOneWidget);
  });
}
