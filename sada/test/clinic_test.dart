import 'dart:io';

import 'package:flutter/material.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sada/clinic_data.dart';
import 'package:sada/store.dart';
import 'package:sada/main.dart';

void main() {
  test('Caseload isolation and local restart', () async {
    final dir = await Directory.systemTemp.createTemp('sada_test');
    try {
      Hive.init(dir.path);
      final root = Library();
      root.state = await Hive.openBox<String>('state');
      root.clips = await Hive.openLazyBox('audio');
      await root.save([
        {'id': 'doorbell', 'answer': 0},
      ], 'ولي الأمر');
      final db = Caseload(root);
      await db.load();
      expect(db.files.length, 5);
      final other = await db.add('رمز', 5);
      await other.update({
        'plan': ['knock'],
        'goal': 6,
        'notes': [
          {'body': 'test', 'date': '2026-01-01T09:30'},
        ],
      });
      await other.lib.save([
        {'id': 'knock', 'answer': 1},
      ], 'الأخصائي');
      expect(root.sessions.length, 1);
      await Hive.close();
      root.state = await Hive.openBox<String>('state');
      root.clips = await Hive.openLazyBox('audio');
      final rebuilt = Caseload(root);
      await rebuilt.load();
      expect(rebuilt.files.length, 6);
      final child = rebuilt.files.singleWhere((f) => f.name == 'رمز');
      expect(child.goal, 6);
      expect(child.plan, ['knock']);
      expect(child.notes.first['body'], 'test');
      expect(child.history.single['rows'][0]['answer'], 1);
      expect(root.sessions.single['rows'][0]['answer'], 0);
      expect(child.weekly, 1);
    } finally {
      await Hive.close();
      await dir.delete(recursive: true);
    }
  });
  testWidgets('Small screen specialist dossier', (t) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
    final f = CaseFile('dummy', Library(), {'name': 'سما', 'age': 4});
    await t.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Dossier(f),
        ),
      ),
    );
    for (final tab in ['الخطة', 'الجلسات', 'ملاحظات', 'الأداء']) {
      await t.tap(find.text(tab).first);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    }
  });
}
