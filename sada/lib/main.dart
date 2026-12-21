import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';

import 'dart:async';

import 'accounts.dart';
import 'store.dart';
import 'catalog.dart';
import 'clinic_data.dart';
import 'play.dart';
import 'journey.dart';
part 'clinic.dart';
part 'signin.dart';

const ink = Color(0xff103d40),
    green = Color(0xff087665),
    mint = Color(0xffd7f5ea),
    gold = Color(0xffffcb7d),
    bg = Color(0xfff3f7f6);
const pages = ['الرئيسية', 'الأصوات', 'التقارير', 'الألعاب', 'المكافآت'];
const icons = [
  Icons.home_rounded,
  Icons.graphic_eq_rounded,
  Icons.bar_chart_rounded,
  Icons.sports_esports_rounded,
  Icons.emoji_events_rounded,
];
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final lib = Library();
    await lib.load();
    runApp(Sada(lib, accounts: true));
  } catch (_) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text('تعذّر فتح السجل المحلي. أعد تشغيل التطبيق.'),
          ),
        ),
      ),
    );
  }
}

class Sada extends StatelessWidget {
  final Library lib;
  final bool accounts;
  const Sada(this.lib, {super.key, this.accounts = false});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'صدى',
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(
      fontFamily: 'Tajawal',
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: green,
        primary: green,
        surface: Colors.white,
        onSurface: ink,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(60, 52),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: mint,
      ),
    ),
    home: accounts ? SignIn(lib) : Home(lib),
  );
}

Text txt(
  String s, [
  double size = 16,
  Color color = ink,
  FontWeight weight = FontWeight.w700,
]) => Text(
  s,
  style: TextStyle(
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: 1.55,
  ),
);
Widget box(Widget child, [Color c = Colors.white]) => Container(
  width: double.infinity,
  padding: const EdgeInsets.all(18),
  margin: const EdgeInsets.only(bottom: 14),
  decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(24)),
  child: child,
);
const gap = SizedBox(height: 14);
Widget wave() => Directionality(
  textDirection: TextDirection.ltr,
  child: Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (final n in [
        10,
        20,
        14,
        32,
        56,
        24,
        44,
        76,
        50,
        28,
        60,
        38,
        14,
        24,
        10,
      ])
        Container(
          width: 6,
          height: n.toDouble(),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            color: n > 55 ? gold : const Color(0xff85e7cc),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
    ],
  ),
);
String date(Entry s) =>
    s['date'].toString().substring(0, 16).replaceFirst('T', '  ');
List<Entry> rows(Entry s) => (s['rows'] as List).cast<Entry>();

class Home extends StatefulWidget {
  final Library lib;
  final Entry? profile;
  const Home(this.lib, {super.key, this.profile});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with WidgetsBindingObserver {
  Library get lib => widget.lib;
  String get childName => widget.profile?['name'] ?? 'آدم';
  int tab = 0;
  int filter = -1;
  bool byGroup = true;
  void choose(int i) => setState(() {
    filter = i == filter ? -1 : i;
  });
  Iterable<String> get visible =>
      lib.sounds.reversed.where((id) => filter < 0 || category(id) == filter);

  String role = 'ولي الأمر';
  bool busy = false;
  final selected = demo.take(3).toSet();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final plan = widget.profile?['plan'];
    if (plan != null) {
      selected
        ..clear()
        ..addAll((plan as List).cast<String>());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    lib.player?.dispose();
    lib.player = null;
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      lib.stop();
    }
  }

  void msg(String s) {
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(s)));
    }
  }

  Future<void> run(Future<void> Function() fn) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await fn();
    } catch (_) {
      await lib.stop();
      msg('تعذّر فتح التسجيل. جرّب ملفًا صوتيًا آخر.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> pick() async {
    final files = await openFiles(
      acceptedTypeGroups: [
        const XTypeGroup(label: 'صوت', mimeTypes: ['audio/*']),
      ],
    );
    int n = 0;
    for (final f in files) {
      try {
        if (await lib.add(f)) {
          n++;
        }
      } catch (_) {
        continue;
      }
    }
    if (files.isNotEmpty) {
      if (n > 0) {
        filter = -1;
      }
      msg(
        'تمت إضافة $n من ${files.length}. نتخطى الملفات المكررة أو غير المدعومة.',
      );
    }
  }

  Future<void> adventure(int stage) async {
    if (selected.isEmpty) {
      msg('اختر تسجيلًا واحدًا على الأقل من مكتبة الأصوات');
      setState(() => tab = 1);
      return;
    }
    final dest = await Navigator.push<int>(
      context,
      MaterialPageRoute(
        builder: (_) => Adventure(lib, stage, role, selected.toList()),
      ),
    );
    if (mounted) setState(() => tab = dest ?? 3);
  }

  Future<void> start() async {
    final done = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => Session(lib, selected.toList(), role)),
    );
    if (mounted && done == true) setState(() => tab = 2);
  }

  Future<void> specialist() async {
    if (busy) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => Clinic(lib)),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final all = lib.sessions.expand(rows).toList();
    final journey = Journey(lib.sessions);
    return Scaffold(
      bottomNavigationBar: NavigationBar(
        selectedIndex: const [0, 3, 1, 4, 2].indexOf(tab),
        onDestinationSelected: busy
            ? null
            : (v) => setState(() => tab = const [0, 3, 1, 4, 2][v]),
        destinations: [
          for (final i in [0, 3, 1, 4, 2])
            NavigationDestination(icon: Icon(icons[i]), label: pages[i]),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              key: ValueKey(tab),
              padding: const EdgeInsets.all(20),
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: ink,
                      child: Icon(Icons.graphic_eq, color: gold),
                    ),
                    const SizedBox(width: 9),
                    txt('صدى', 27),
                    const Spacer(),
                    if (widget.profile != null)
                      TextButton.icon(
                        onPressed: busy ? null : () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('ملفات الأطفال'),
                      )
                    else ...[
                      if (Navigator.canPop(context))
                        IconButton(
                          tooltip: 'تسجيل الدخول',
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.login),
                        ),
                      DropdownButton<String>(
                        value: role,
                        underline: const SizedBox(),
                        items: [
                          for (final r in ['ولي الأمر', 'الأخصائي'])
                            DropdownMenuItem(value: r, child: txt(r, 14)),
                        ],
                        onChanged: busy
                            ? null
                            : (r) {
                                if (r == 'الأخصائي') specialist();
                              },
                      ),
                    ],
                  ],
                ),
                gap,
                txt(
                  widget.profile == null
                      ? 'آدم  •  ٤ سنوات   /   ملف تجريبي محلي'
                      : "$childName  •  ${widget.profile!['age']} سنوات  /  حساب ولي الأمر",
                  14,
                  green,
                ),
                gap,
                if (tab == 3)
                  JourneyBoard(
                    journey,
                    adventure,
                    selected.length,
                    () => setState(() => tab = 1),
                  )
                else if (tab == 4)
                  Collection(journey, () => setState(() => tab = 3))
                else if (tab == 0) ...[
                  Material(
                    color: const Color(0xffffedc9),
                    borderRadius: BorderRadius.circular(24),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => setState(() => tab = 3),
                      child: Column(
                        children: [
                          SizedBox(
                            height: 100,
                            width: double.infinity,
                            child: CustomPaint(
                              painter: Landscape(1, 1, 3, true),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Align(
                                  alignment: AlignmentDirectional.topStart,
                                  child: txt('مغامرات $childName', 21),
                                ),
                              ),
                            ),
                          ),
                          ListTile(
                            leading: const Icon(
                              Icons.sports_esports_rounded,
                              color: ink,
                              size: 32,
                            ),
                            title: txt('العب واكتشف', 17),
                            subtitle: Text(
                              '${journey.won.length} من 9 مراحل  •  ${journey.stars} نجمة',
                            ),
                            trailing: const Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 18,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  gap,
                  box(
                    Column(
                      children: [
                        txt('جلسة استماع حرّة', 20, Colors.white),
                        txt(
                          '${selected.length} أصوات مختارة  •  محاولة لكل صوت',
                          14,
                          mint,
                        ),
                        gap,
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: gold,
                              foregroundColor: ink,
                            ),
                            onPressed: selected.isEmpty ? null : start,
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('ابدأ الجلسة'),
                          ),
                        ),
                        TextButton(
                          onPressed: () => setState(() => tab = 1),
                          child: txt('تعديل أصوات الجلسة', 14, Colors.white),
                        ),
                      ],
                    ),
                    ink,
                  ),
                  Row(
                    children: [
                      Expanded(child: txt('ملخص النشاط', 20)),
                      TextButton(
                        onPressed: () => setState(() => tab = 2),
                        child: const Text('التقرير الكامل'),
                      ),
                    ],
                  ),
                  gap,
                  metrics(all),
                  if (lib.sessions.length > 1)
                    box(RecentSessions(lib.sessions)),
                  if (lib.sessions.isNotEmpty)
                    box(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          txt('آخر جلسة'),
                          Text(date(lib.sessions.first)),
                          TextButton(
                            onPressed: () => setState(() => tab = 2),
                            child: const Text('عرض التقرير'),
                          ),
                        ],
                      ),
                    ),
                  box(
                    txt(
                      'للتجربة مع شخص بالغ فقط. الأصوات المولّدة غير معايرة ولم تعتمدها الأخصائية للاستخدام مع الأطفال.',
                      14,
                      ink,
                      FontWeight.w500,
                    ),
                    const Color(0xffffefd6),
                  ),
                ] else if (tab == 1) ...[
                  Row(
                    children: [
                      Expanded(child: txt('مكتبة الأصوات', 21)),
                      FilledButton.icon(
                        onPressed: busy ? null : () => run(pick),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text(
                          'استيراد أصوات',
                          style: TextStyle(fontSize: 14),
                        ),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          minimumSize: const Size(0, 42),
                        ),
                      ),
                    ],
                  ),
                  gap,
                  Categories(lib, filter, choose),
                  gap,
                  if (filter >= 0)
                    Row(
                      children: [
                        Expanded(child: txt(groups[filter].$1, 18)),
                        TextButton(
                          onPressed: () => choose(filter),
                          child: const Text('عرض الكل'),
                        ),
                      ],
                    ),
                  if (visible.isEmpty && filter >= 0)
                    box(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          txt('لا توجد تسجيلات لهذه المجموعة بعد.'),
                          const Text(
                            'استورد ملفًا بأحد الأسماء التالية ليظهر هنا تلقائيًا.',
                          ),
                          for (final k in groups[filter].$4.split(' '))
                            Text('${labels[k]}  •  ${k}_1.wav'),
                        ],
                      ),
                    ),

                  gap,
                  const Text(
                    'يدعم WAV وMP3 وM4A حتى ٣٠ ثانية و١٥ ميجابايت. تظهر الأسماء غير المعروفة في «أخرى».',
                    style: TextStyle(fontSize: 13),
                  ),
                  gap,
                  Row(
                    children: [
                      Expanded(
                        child: txt('المختار للجلسة  ·  ${selected.length}', 14),
                      ),
                      TextButton(
                        onPressed: () => setState(selected.clear),
                        child: const Text('إلغاء الكل'),
                      ),
                    ],
                  ),
                  if (selected.isNotEmpty)
                    FilledButton(
                      onPressed: busy ? null : start,
                      child: Text('ابدأ الجلسة (${selected.length})'),
                    ),
                  gap,
                  if (busy) const LinearProgressIndicator(),
                  for (final id in visible)
                    Card(
                      elevation: 0,
                      color: Colors.white,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 6,
                        ),
                        leading: Checkbox(
                          value: selected.contains(id),
                          onChanged: (_) => toggle(id),
                        ),
                        onTap: () => toggle(id),
                        title: Text(title(id)),
                        subtitle: Text(demo.contains(id) ? 'تجريبي مولّد' : id),
                        trailing: IconButton(
                          tooltip: 'استماع',
                          onPressed: busy
                              ? null
                              : () => run(() => lib.play(id)),
                          icon: const Icon(
                            Icons.play_circle_outline,
                            color: green,
                            size: 32,
                          ),
                        ),
                      ),
                    ),
                  gap,
                  FilledButton(
                    onPressed: selected.isEmpty || busy ? null : start,
                    child: const Text('ابدأ الجلسة'),
                  ),
                ] else ...[
                  txt(
                    role == 'الأخصائي' ? 'متابعة الحالة' : 'تقرير الاستجابة',
                    22,
                  ),
                  gap,
                  metrics(all),
                  if (all.isEmpty)
                    box(txt('هنا هتظهر نتائج أول جلسة بعد حفظها.'))
                  else
                    ...report(all),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void toggle(String s) => setState(() {
    if (!selected.remove(s)) selected.add(s);
  });
  Widget metrics(List<Entry> all) => box(
    Row(
      children: [
        for (final item in [
          ('الجلسات', '${lib.sessions.length}'),
          ('المحاولات', '${all.length}'),
          ('الاستجابة', Stats(all).percent),
        ])
          Expanded(
            child: Column(
              children: [txt(item.$2, 23, green), txt(item.$1, 13)],
            ),
          ),
      ],
    ),
  );

  List<Widget> report(List<Entry> all) {
    final summary = Stats(all);
    final ids = all.map((e) => e['id'] as String).toSet();
    final categories = ids.map(category).toSet();
    return [
      box(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              children: [
                for (final group in [true, false])
                  ChoiceChip(
                    label: Text(group ? 'حسب المجموعة' : 'حسب التسجيل'),
                    selected: group == byGroup,
                    onSelected: (_) => setState(() => byGroup = group),
                  ),
              ],
            ),
            gap,
            if (byGroup)
              for (final c in categories)
                bar(
                  groups[c].$1,
                  Stats(all.where((e) => category(e['id']) == c)),
                )
            else
              for (final id in ids)
                bar(id, Stats(all.where((e) => e['id'] == id))),
            const Text(
              'النسبة من المحاولات المؤكدة فقط. الشرطة تعني عدم وجود محاولات مؤكدة. هذه ملاحظات وليست تشخيصًا.',
            ),
          ],
        ),
      ),
      box(
        Column(
          children: [
            for (int i = 0; i < 4; i++)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [Text(answers[i]), txt('${summary.counts[i]}')],
              ),
          ],
        ),
        mint,
      ),
      if (lib.sessions.length > 1) box(RecentSessions(lib.sessions)),
      txt('سجل الجلسات', 19),
      gap,
      for (final s in lib.sessions)
        Card(
          elevation: 0,
          color: Colors.white,
          child: ExpansionTile(
            title: Text(
              s['stage'] == null
                  ? date(s)
                  : '${stageName(s['stage'])}\n${date(s)}',
            ),
            subtitle: Text(
              "${s['role']}  •  ${rows(s).length} محاولات  •  ${Stats(rows(s)).percent}",
            ),
            children: [
              if ((s['note'] ?? '').toString().isNotEmpty)
                ListTile(
                  title: const Text('ملاحظة المرافق'),
                  subtitle: Text(s['note']),
                ),
              for (final r in rows(s))
                ListTile(
                  title: Text(title(r['id'])),
                  subtitle: Text(answers[r['answer']]),
                ),
            ],
          ),
        ),
      gap,
      OutlinedButton.icon(
        icon: const Icon(Icons.copy),
        label: const Text('نسخ ملخص التقرير'),
        onPressed: () async {
          await Clipboard.setData(
            ClipboardData(
              text: [
                'صدى | تقرير • $childName',
                'الجلسات: ${lib.sessions.length}',
                'الاستجابة: ${summary.percent} من ${summary.valid} محاولة مؤكدة',
                for (final id in ids)
                  '${title(id)}: ${Stats(all.where((e) => e['id'] == id)).percent}',
                'ملاحظات تجريبية فقط',
              ].join('\n'),
            ),
          );
          msg('تم نسخ الملخص');
        },
      ),
    ];
  }

  Widget bar(String id, Stats s) => Column(
    children: [
      Row(
        children: [
          Expanded(child: txt(title(id), 15)),
          Text('${s.counts[0]} / ${s.valid}   •   ${s.percent}'),
        ],
      ),
      const SizedBox(height: 6),
      LinearProgressIndicator(
        value: s.valid == 0 ? 0 : s.counts[0] / s.valid,
        minHeight: 9,
        borderRadius: BorderRadius.circular(9),
        backgroundColor: mint,
      ),
      gap,
    ],
  );
}

class Session extends StatefulWidget {
  final Library lib;
  final List<String> ids;
  final String role;
  final String? childName;
  const Session(this.lib, this.ids, this.role, {super.key, this.childName});
  @override
  State<Session> createState() => _SessionState();
}

class _SessionState extends State<Session> {
  final results = <Entry>[];
  final note = TextEditingController();
  bool busy = false, played = false;
  String error = '';
  String get current => widget.ids[results.length];
  @override
  void dispose() {
    note.dispose();
    widget.lib.stop();
    super.dispose();
  }

  Future<void> play() async {
    setState(() {
      busy = true;
      error = '';
      played = false;
    });
    try {
      await widget.lib.play(current);
      played = true;
    } catch (_) {
      await widget.lib.stop();
      error = 'تعذّر تشغيل التسجيل بالكامل. أعد المحاولة.';
    }
    if (mounted) setState(() => busy = false);
  }

  void record(int a) => setState(() {
    results.add({'id': current, 'answer': a});
    played = false;
    error = '';
  });
  Future<void> save() async {
    setState(() => busy = true);
    try {
      await widget.lib.save(results, widget.role, note: note.text.trim());
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          error = 'تعذّر الحفظ. حاول مجددًا.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = results.length == widget.ids.length;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.childName == null
              ? (done ? 'اكتملت الجلسة' : 'جلسة الاستماع')
              : '${done ? "مراجعة" : "جلسة"} • ${widget.childName}',
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(22),
            children: [
              if (done) ...[
                box(
                  Column(
                    children: [
                      const Icon(Icons.stars_rounded, color: gold, size: 104),
                      txt('أحسنت!', 30, Colors.white),
                      txt('اكتملت ${results.length} محاولات', 18, mint),
                    ],
                  ),
                  ink,
                ),
                TextField(
                  controller: note,
                  enabled: !busy,
                  maxLength: 200,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'ملاحظة الجلسة (اختياري)',
                    hintText: 'اكتب ملاحظة تجريبية دون بيانات شخصية',
                    border: OutlineInputBorder(),
                  ),
                ),
                for (final r in results)
                  ListTile(
                    title: Text(title(r['id'])),
                    subtitle: Text(answers[r['answer']]),
                  ),
                gap,
                FilledButton(
                  onPressed: busy ? null : save,
                  child: const Text('حفظ وعرض التقرير'),
                ),
              ] else ...[
                txt(
                  'المحاولة ${results.length + 1} من ${widget.ids.length}',
                  18,
                ),
                gap,
                LinearProgressIndicator(
                  value: results.length / widget.ids.length,
                ),
                gap,
                box(
                  Column(
                    children: [
                      txt('لوحة المرافق  •  ${title(current)}', 15, mint),
                      gap,
                      wave(),
                      gap,
                      txt('أبقِ الشاشة بعيدًا عن نظر الطفل', 15, Colors.white),
                    ],
                  ),
                  ink,
                ),
                FilledButton.icon(
                  onPressed: busy ? null : play,
                  icon: const Icon(Icons.volume_up_rounded),
                  label: Text(played ? 'إعادة التشغيل' : 'تشغيل الصوت'),
                ),
                gap,
                txt('ماذا لاحظت؟', 18),
                gap,
                for (int i = 0; i < 4; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const [
                          mint,
                          Color(0xffe1ecf9),
                          Color(0xffffefd6),
                          Color(0xffe6e9ed),
                        ][i],
                        foregroundColor: ink,
                      ),
                      icon: Icon(
                        const [
                          Icons.check_circle_outline,
                          Icons.remove_circle_outline,
                          Icons.help_outline,
                          Icons.block,
                        ][i],
                      ),
                      onPressed: !busy && (played || i == 3)
                          ? () => record(i)
                          : null,
                      label: Text(answers[i]),
                    ),
                  ),
              ],
              if (error.isNotEmpty) txt(error, 15, Colors.red),
              if (results.isNotEmpty)
                TextButton(
                  onPressed: busy
                      ? null
                      : () => setState(() {
                          results.removeLast();
                          played = false;
                          error = '';
                        }),
                  child: const Text('تراجع عن آخر تسجيل'),
                ),
              const Center(child: Text('الخروج قبل الحفظ يلغي الجلسة')),
            ],
          ),
        ),
      ),
    );
  }
}
