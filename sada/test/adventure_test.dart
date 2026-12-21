import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sada/main.dart';
import 'package:sada/journey.dart';
import 'package:sada/store.dart';

import 'widget_test.dart' show MemoryLibrary;

void main() {
  test('stars count once; progression independent of results', () {
    final j = Journey([
      {'stage': 0},
      {'stage': 0},
      {'role': 'parent'},
    ]);
    expect(j.stars, 2);
    expect(j.open(1), true);
    expect(j.open(2), false);
    expect(
      Journey([
        for (int i = 0; i < 9; i++) {'stage': i},
      ]).stars,
      27,
    );
  });
  testWidgets('Play each world on a narrow phone', (t) async {
    t.view.physicalSize = const Size(375, 812);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final lib = MemoryLibrary();
    await t.pumpWidget(Sada(lib));
    Future<void> click(Finder f) async {
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await click(find.text('الألعاب'));
    for (int k = 0; k < 9; k++) {
      await click(find.byKey(ValueKey('stage$k')));
      for (int a = 0; a < 2 + k % 3; a++) {
        await click(find.text('تشغيل الصوت'));
        await click(find.text(answers[a % 3]));
        await click(find.byKey(const ValueKey('target')));
        await t.pump(const Duration(milliseconds: 1100));
        await t.pumpAndSettle();
      }
      await click(find.text('حفظ المرحلة'));
      await click(find.text('افتح ألبوم المكافآت'));
      expect(lib.sessions.length, k + 1);
      await click(find.text('الألعاب'));
    }
    expect(Journey(lib.sessions).medals, 3);
  });
}
