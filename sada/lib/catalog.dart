import 'package:flutter/material.dart';

import 'store.dart';

const groups = [
  ('المنزل', Icons.cottage_rounded, Color(0xffffe9cf), 'doorbell knock tap'),
  ('الحيوانات', Icons.pets_rounded, Color(0xffd4f3e7), 'cat dog cow'),
  ('الطبيعة', Icons.forest_rounded, Color(0xffdef0fc), 'rain waves bird'),
  (
    'الحركة',
    Icons.directions_walk_rounded,
    Color(0xfff5e3f3),
    'clap steps paper',
  ),
  (
    'المواصلات',
    Icons.directions_car_filled_rounded,
    Color(0xffe6e3fc),
    'bike car train',
  ),
  ('الآلات', Icons.piano_rounded, Color(0xffffe4dc), 'drum piano shaker'),
  ('أخرى', Icons.audio_file_rounded, Color(0xffe4ebee), ''),
];

int category(String id) {
  final stem = id.toLowerCase().split('.').first.split('_').first;
  final i = groups.indexWhere((g) => g.$4.split(' ').contains(stem));
  return i < 0 ? groups.length - 1 : i;
}

class Categories extends StatelessWidget {
  final Library lib;
  final int active;
  final ValueChanged<int> choose;
  const Categories(this.lib, this.active, this.choose, {super.key});
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, b) {
        final cols = b.maxWidth > 480 ? 3 : 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (int i = 0; i < groups.length; i++)
              if (i != 6 || lib.sounds.any((s) => category(s) == i))
                SizedBox(
                  width: (b.maxWidth - 10 * (cols - 1)) / cols,
                  child: Material(
                    color: groups[i].$3,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => choose(i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(
                            width: 2,
                            color: active == i
                                ? const Color(0xff087665)
                                : Colors.transparent,
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              groups[i].$2,
                              size: 26,
                              color: const Color(0xff164f50),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    groups[i].$1,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                  Text(
                                    'المتاح: ${lib.sounds.where((s) => category(s) == i).length}',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }
}

class RecentSessions extends StatelessWidget {
  final List<Entry> sessions;
  const RecentSessions(this.sessions, {super.key});
  @override
  Widget build(BuildContext context) {
    final recent = sessions.take(5).toList().reversed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'الاستجابة عبر الجلسات',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final s in recent)
              Expanded(
                child: column(
                  Stats((s['rows'] as List).cast<Entry>()),
                  s['date'].toString().substring(5, 10),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        const Text(
          'الأحدث يسارًا. قد تختلف التسجيلات وعدد المحاولات بين الجلسات.',
          style: TextStyle(fontSize: 13),
        ),
      ],
    );
  }

  Widget column(Stats stats, String date) => Column(
    children: [
      Text(stats.percent, style: const TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      Container(
        width: 24,
        height: 84,
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: const Color(0xffecf4f2),
          borderRadius: BorderRadius.circular(9),
        ),
        child: FractionallySizedBox(
          widthFactor: 1,
          heightFactor: stats.valid == 0 ? 0 : stats.counts[0] / stats.valid,
          child: const ColoredBox(color: Color(0xff087665)),
        ),
      ),
      const SizedBox(height: 6),
      Text(
        date,
        textDirection: TextDirection.ltr,
        style: const TextStyle(fontSize: 12),
      ),
    ],
  );
}
