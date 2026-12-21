import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'store.dart';

const worlds = ['حديقة الورد', 'رحلة القارب', 'سماء النجوم'];
const badges = ['البستاني', 'البحّار', 'المستكشف'];
const symbols = [
  Icons.local_florist_rounded,
  Icons.sailing_rounded,
  Icons.auto_awesome,
];
const colors = [Color(0xff116653), Color(0xff165586), Color(0xff473e87)];
const light = [Color(0xffdcf6df), Color(0xffd9f1ff), Color(0xffede6ff)];
const sun = Color(0xffffcf6d);
const tasks = [
  'المس البرعم لتُزهر الحديقة',
  'اسحب القارب إلى اليسار أو المس الشاطئ',
  'المس النجمة المضيئة لتُكمل الشكل',
];
String stageName(int id) => '${worlds[id ~/ 3]} • المرحلة ${id % 3 + 1}';

class Journey {
  final Set<int> won;
  Journey(List<Entry> history)
    : won = history
          .map((s) => s['stage'])
          .whereType<int>()
          .where((id) => id >= 0 && id < 9)
          .toSet();
  bool open(int id) => id % 3 == 0 || won.contains(id - 1);
  int get stars => won.fold(0, (sum, id) => sum + id % 3 + 2);
  int get medals => won.where((id) => id % 3 == 2).length;
}

class JourneyBoard extends StatelessWidget {
  final Journey progress;
  final ValueChanged<int> onPlay;
  final VoidCallback edit;
  final int count;
  const JourneyBoard(
    this.progress,
    this.onPlay,
    this.count,
    this.edit, {
    super.key,
  });
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text(
        'خريطة المغامرات',
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      ),
      const Text(
        'اختر عالمًا ثم اضغط رقم المرحلة. تتغيّر اللعبة بعد تسجيل الملاحظة فقط.',
      ),
      const SizedBox(height: 10),
      Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: ListTile(
          leading: const Icon(Icons.library_music_outlined),
          title: Text('التسجيلات المختارة: $count'),
          subtitle: Text(
            count == 0 ? 'اختر صوتًا للبدء' : 'تتكرر بالتتابع عند الحاجة',
          ),
          trailing: const Icon(Icons.tune),
          onTap: edit,
        ),
      ),
      const SizedBox(height: 14),
      for (int w = 0; w < 3; w++)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Material(
            color: light[w],
            borderRadius: BorderRadius.circular(24),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                SizedBox(
                  height: 106,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CustomPaint(painter: Landscape(w, 1, 3, true)),
                      PositionedDirectional(
                        top: 12,
                        start: 15,
                        child: Text(
                          worlds[w],
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                            color: w == 2 ? Colors.white : colors[w],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      for (int i = 0; i < 3; i++)
                        Expanded(child: stage(context, w * 3 + i)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      const Text(
        'المراحل للعب فقط. لا يتغير مستوى الصوت تلقائيًا. العرض للبالغين حتى اعتماد المحتوى.',
      ),
    ],
  );
  Widget stage(BuildContext context, int id) {
    final w = id ~/ 3;
    final open = progress.open(id);
    final done = progress.won.contains(id);
    return Column(
      children: [
        IconButton.filled(
          key: ValueKey('stage$id'),
          tooltip: stageName(id),
          style: IconButton.styleFrom(
            backgroundColor: colors[w],
            fixedSize: const Size(48, 48),
          ),
          onPressed: open && count > 0 ? () => onPlay(id) : null,
          icon: open
              ? Text(
                  '${id % 3 + 1}',
                  style: const TextStyle(
                    fontSize: 21,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                )
              : const Icon(Icons.lock_outline, size: 19),
        ),
        const SizedBox(height: 5),
        Text(
          done
              ? 'تمت • أعد اللعب'
              : !open
              ? 'مغلقة'
              : id % 3 == 0
              ? 'محاولتان'
              : '${id % 3 + 2} محاولات',
          style: TextStyle(fontSize: 12, color: colors[w]),
        ),
      ],
    );
  }
}

class Collection extends StatelessWidget {
  final Journey progress;
  final VoidCallback play;
  const Collection(this.progress, this.play, {super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text(
        'ألبوم المكافآت',
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: const Color(0xff103d40),
        ),
        child: Column(
          children: [
            const Icon(Icons.emoji_events_rounded, color: sun, size: 60),
            Text(
              '${progress.stars} / 27 نجمة',
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            Text(
              '${progress.won.length} من 9 مراحل   •   ${progress.medals} من 3 أوسمة',
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 15),
            LinearProgressIndicator(
              value: progress.stars / 27,
              color: sun,
              backgroundColor: Colors.white24,
              minHeight: 8,
              borderRadius: BorderRadius.circular(10),
            ),
          ],
        ),
      ),
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'نجمة لكل محاولة عند إتمام المرحلة لأول مرة، مهما كانت الاستجابة. أكمل مراحل العالم الثلاث لنيل وسامه.',
        ),
      ),
      for (int w = 0; w < 3; w++)
        Card(
          elevation: 0,
          color: light[w],
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: progress.won.contains(w * 3 + 2)
                      ? sun
                      : Colors.white70,
                  child: Icon(symbols[w], color: colors[w]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'وسام ${badges[w]}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                      Text(worlds[w]),
                      Wrap(
                        children: [
                          for (int j = 0; j < 3; j++)
                            for (int k = 0; k < j + 2; k++)
                              Icon(
                                Icons.star_rounded,
                                size: 19,
                                color: progress.won.contains(w * 3 + j)
                                    ? const Color(0xffd0810c)
                                    : Colors.black26,
                              ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (!progress.won.contains(w * 3 + 2))
                  const Icon(Icons.lock_outline, size: 19),
              ],
            ),
          ),
        ),
      const SizedBox(height: 12),
      FilledButton(onPressed: play, child: const Text('العودة إلى المغامرات')),
    ],
  );
}

// The artwork is silent and only interactive after the adult records a trial.
class Landscape extends CustomPainter {
  final int w, n;
  final double step;
  final bool banner;
  Landscape(this.w, this.step, this.n, [this.banner = false]);
  static const sky = [
    Offset(.16, .59),
    Offset(.36, .29),
    Offset(.62, .57),
    Offset(.83, .25),
  ];
  static Offset bud(int i, int n) =>
      Offset((i + .5) / n, i.isEven ? 0.56 : .44);
  @override
  void paint(Canvas c, Size s) {
    c.save();
    c.clipRect(Offset.zero & s);
    final x = s.width, y = s.height;
    Offset p(double a, double b) => Offset(a * x, b * y);
    final pen = Paint()..isAntiAlias = true;
    void dot(Offset center, double r, Color color) =>
        c.drawCircle(center, r, pen..color = color);
    void line(Offset a, Offset b, double width, Color color) => c.drawLine(
      a,
      b,
      pen
        ..color = color
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
    void hill(double a, double b, double dx, double dy, Color col) =>
        c.drawOval(
          Rect.fromCenter(center: p(a, b), width: x * dx, height: y * dy),
          pen..color = col,
        );
    final palette = [
      [const Color(0xffbcece3), const Color(0xfffff4c7)],
      [const Color(0xffaae4fc), const Color(0xfffff2d0)],
      [const Color(0xff27295f), const Color(0xff675caa)],
    ][w];
    c.drawRect(
      Offset.zero & s,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: palette,
        ).createShader(Offset.zero & s),
    );
    if (w < 2) {
      dot(p(.15, .24), y * .14, sun);
      for (final a in [.3, .68]) {
        if (banner && a > .5) continue;
        for (int j = -1; j <= 1; j++) {
          dot(
            p(a + j * .055, .23 + j.abs() * .022),
            y * (j == 0 ? 0.07 : .047),
            Colors.white70,
          );
        }
      }
    }
    if (w == 0) {
      hill(.18, 1, 1.5, .97, const Color(0xff8bcdb0));
      hill(.87, 1, 1.55, .8, const Color(0xff52ad85));
      hill(.34, 1.14, 2, .85, const Color(0xff257c66));
      for (int i = 0; i < n; i++) {
        final b = bud(i, n);
        final a = p(b.dx, b.dy + (banner ? 0.13 : 0));
        final r = banner ? 9.0 : math.min(19.0, x / n * .235);
        line(a, a + Offset(0, y * .24), 5, const Color(0xff18684d));
        line(
          a + Offset(0, y * .18),
          a + Offset(r, y * .11),
          8,
          const Color(0xff8cda7e),
        );
        final f = banner ? 1.0 : (step - i).clamp(0, 1).toDouble();
        if (f < 1) dot(a, r + 3, Colors.white70);
        for (int j = 0; j < 6; j++) {
          dot(
            a + Offset.fromDirection(j * math.pi / 3 + f * .6, r * f),
            r * .72 * f,
            [Colors.white, const Color(0xffff907e), sun][i % 3],
          );
        }
        dot(a, r * .59, i % 3 == 2 ? Colors.white : sun);
      }
    } else if (w == 1) {
      hill(.13, .61, .34, .33, const Color(0xff8cb8ac));
      for (int j = 0; j < 4; j++) {
        for (int i = 0; i < 6; i++) {
          hill(
            i * .22,
            .86 + j * .105,
            .38,
            .66,
            [
              const Color(0xff69cbd6),
              const Color(0xff33adc3),
              const Color(0xff1882ac),
              const Color(0xff165585),
            ][j],
          );
        }
      }
      hill(.025, .84, .32, .35, const Color(0xffffd688));
      line(p(.1, .73), p(.1, .36), 3, const Color(0xff276187));
      c.drawPath(
        Path()
          ..moveTo(.1 * x, .36 * y)
          ..relativeLineTo(.09 * x, .055 * y)
          ..relativeLineTo(-.09 * x, .055 * y)
          ..close(),
        pen..color = const Color(0xffff725d),
      );
      final a = p(banner ? 0.39 : .83 - .66 * step / n, .68);
      final r = banner ? 28.0 : 36.0;
      c.save();
      c.translate(a.dx, a.dy);
      c.rotate(math.sin(step * math.pi) * .08);
      c.drawPath(
        Path()
          ..moveTo(-r, 0)
          ..lineTo(r, 0)
          ..lineTo(r * .6, r * .42)
          ..lineTo(-r * .55, r * .42)
          ..close(),
        pen..color = const Color(0xffca5441),
      );
      c.drawPath(
        Path()
          ..moveTo(0, -r * 1.5)
          ..lineTo(-r * .9, -4)
          ..lineTo(0, -4)
          ..close(),
        pen..color = Colors.white,
      );
      c.drawPath(
        Path()
          ..moveTo(4, -r * 1.15)
          ..lineTo(r * .75, -4)
          ..lineTo(4, -4)
          ..close(),
        pen..color = sun,
      );
      c.restore();
    } else {
      for (int i = 1; i < 45; i++) {
        dot(
          p((i * .371) % 1, (i * i * .143) % 1),
          1 + i % 3 * .45,
          Colors.white54,
        );
      }
      hill(.16, 1.2, 1.9, .86, const Color(0xff40397b));
      hill(.9, 1.25, 1.8, 1, const Color(0xff232957));
      for (int i = 0; i < n; i++) {
        final a = p(sky[i].dx, sky[i].dy + (banner ? 0.16 : 0));
        final r = banner ? 12.0 : 21.0;
        final on = banner || step > i;
        if (i > 0 && on) {
          line(
            p(sky[i - 1].dx, sky[i - 1].dy + (banner ? 0.16 : 0)),
            a,
            3,
            Colors.white70,
          );
        }
        if (on || i == step.floor()) dot(a, r * 1.5, Colors.white24);
        final path = Path();
        for (int j = 0; j < 10; j++) {
          final v =
              a +
              Offset.fromDirection(
                j * math.pi / 5 - math.pi / 2,
                r * (j.isEven ? 1 : .5),
              );
          if (j == 0) {
            path.moveTo(v.dx, v.dy);
          } else {
            path.lineTo(v.dx, v.dy);
          }
        }
        c.drawPath(
          path..close(),
          pen
            ..color = on
                ? sun
                : i == step.floor()
                ? Colors.white
                : Colors.white30,
        );
      }
    }
    c.restore();
  }

  @override
  bool shouldRepaint(Landscape old) =>
      old.step != step || old.n != n || old.w != w || old.banner != banner;
}
