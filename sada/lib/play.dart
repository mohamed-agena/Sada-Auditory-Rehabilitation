import 'package:flutter/material.dart';

import 'store.dart';
import 'journey.dart';

class Adventure extends StatefulWidget {
  final Library lib;
  final int id;
  final String role;
  final List<String> playlist;
  const Adventure(this.lib, this.id, this.role, this.playlist, {super.key});
  @override
  State<Adventure> createState() => _AdventureState();
}

class _AdventureState extends State<Adventure> {
  int get w => widget.id ~/ 3;
  int get n => widget.id % 3 + 2;
  final records = <Entry>[];
  int get i => records.length;
  bool heard = false, busy = false, game = false, finished = false;
  late final bool replay = Journey(widget.lib.sessions).won.contains(widget.id);
  String get sound => widget.playlist[i % widget.playlist.length];
  double drag = 0;
  String message = '';
  @override
  void dispose() {
    widget.lib.stop();
    super.dispose();
  }

  Future<void> listen() async {
    if (busy) return;
    setState(() {
      busy = true;
      heard = false;
      message = '';
    });
    try {
      await widget.lib.play(sound);
      heard = true;
    } catch (_) {
      await widget.lib.stop();
      message = 'توقف التسجيل. حاول مرة أخرى.';
    }
    if (mounted) setState(() => busy = false);
  }

  void record(int answer) {
    if (!heard || busy) return;
    setState(() {
      records.add({'id': sound, 'answer': answer});
      game = true;
      heard = false;
      drag = 0;
    });
  }

  Future<void> advance() async {
    if (busy || !game) return;
    setState(() {
      busy = true;
      drag = 1;
    });
    await Future.delayed(const Duration(milliseconds: 950));
    if (!mounted) return;
    setState(() {
      game = false;
      busy = false;
    });
  }

  Future<void> save() async {
    if (busy) return;
    setState(() {
      busy = true;
      message = '';
    });
    try {
      await widget.lib.save(records, widget.role, stage: widget.id);
      finished = true;
    } catch (_) {
      message = 'تعذّر الحفظ. أعد المحاولة.';
    }
    if (mounted) setState(() => busy = false);
  }

  Widget scene() {
    final point = w == 0
        ? Landscape.bud(i - 1, n)
        : w == 1
        ? const Offset(.1, .58)
        : Landscape.sky[i - 1];
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: AspectRatio(
        aspectRatio: 1.12,
        child: LayoutBuilder(
          builder: (context, b) {
            return Stack(
              fit: StackFit.expand,
              children: [
                TweenAnimationBuilder<double>(
                  duration: Duration(
                    milliseconds: drag > 0 && drag < 1 ? 60 : 550,
                  ),
                  tween: Tween(begin: i - 1.0, end: i - 1 + drag),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, child) =>
                      CustomPaint(painter: Landscape(w, value, n)),
                ),
                if (!busy && w == 1)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragUpdate: (e) {
                      setState(
                        () => drag = (drag - e.delta.dx / (b.maxWidth * .45))
                            .clamp(0, 1)
                            .toDouble(),
                      );
                    },
                    onHorizontalDragEnd: (_) {
                      if (drag > .65) {
                        advance();
                      } else {
                        setState(() => drag = 0);
                      }
                    },
                  ),
                if (!busy)
                  Positioned(
                    left: point.dx * b.maxWidth - 36,
                    top: point.dy * b.maxHeight - 36,
                    width: 72,
                    height: 72,
                    child: Semantics(
                      button: true,
                      label: tasks[w],
                      child: GestureDetector(
                        key: const ValueKey('target'),
                        behavior: HitTestBehavior.opaque,
                        onTap: advance,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final done = i == n && !game;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          stageName(widget.id),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (int j = 0; j < n; j++)
                      Icon(
                        Icons.star_rounded,
                        size: 38,
                        color: j < i ? const Color(0xffe9a019) : Colors.black12,
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                if (game) ...[
                  scene(),
                  const SizedBox(height: 22),
                  Text(
                    tasks[w],
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextButton(
                    onPressed: busy ? null : advance,
                    child: const Text('مساعدة المرافق'),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => setState(() {
                            records.removeLast();
                            game = false;
                          }),
                    child: const Text('تصحيح الملاحظة'),
                  ),
                ] else if (done) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: AspectRatio(
                      aspectRatio: 1.55,
                      child: CustomPaint(
                        painter: Landscape(w, n.toDouble(), n),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    finished
                        ? (replay
                              ? 'أحسنت في إعادة المرحلة!'
                              : n == 2
                              ? 'أضفت نجمتين إلى ألبومك!'
                              : 'أضفت $n نجوم إلى ألبومك!')
                        : 'اكتملت المغامرة!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 22,
                    ),
                  ),
                  const SizedBox(height: 15),
                  if (!finished) ...[
                    for (final row in records)
                      ListTile(
                        dense: true,
                        title: Text(title(row['id'])),
                        subtitle: Text(answers[row['answer']]),
                      ),
                    FilledButton(
                      onPressed: busy ? null : save,
                      child: const Text('حفظ المرحلة'),
                    ),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => setState(() {
                              records.removeLast();
                            }),
                      child: const Text('تصحيح آخر ملاحظة'),
                    ),
                  ] else ...[
                    if (!replay)
                      Text(
                        widget.id % 3 == 2
                            ? 'حصلت على وسام ${badges[w]}'
                            : 'فتحت المرحلة ${widget.id % 3 + 2}',
                        textAlign: TextAlign.center,
                      ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, 4),
                      child: const Text('افتح ألبوم المكافآت'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, 3),
                      child: const Text('خريطة المغامرات'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, 2),
                      child: const Text('تقرير المرافق'),
                    ),
                  ],
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: light[w],
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      children: [
                        Icon(symbols[w], color: colors[w], size: 46),
                        Text(
                          'المحاولة ${i + 1} من $n • ${title(sound)}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Text(
                          'للمرافق فقط • أبقِ الشاشة بعيدًا عن الطفل. سجّل الملاحظة ثم اعرض اللعبة.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: busy ? null : listen,
                    icon: const Icon(Icons.volume_up),
                    label: Text(heard ? 'إعادة التشغيل' : 'تشغيل الصوت'),
                  ),
                  const SizedBox(height: 12),
                  for (int j = 0; j < 3; j++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: FilledButton.tonal(
                        onPressed: heard && !busy ? () => record(j) : null,
                        child: Text(answers[j]),
                      ),
                    ),
                  const Text(
                    'لو المحاولة غير صالحة، أعد تشغيلها قبل تسجيل الملاحظة. الخروج قبل الحفظ يلغي المرحلة.',
                    textAlign: TextAlign.center,
                  ),
                ],
                if (message.isNotEmpty) Text(message),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
