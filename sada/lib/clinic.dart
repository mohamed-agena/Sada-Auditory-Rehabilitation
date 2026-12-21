part of 'main.dart';

const navy = Color(0xff182e51),
    blue = Color(0xff315cb4),
    fog = Color(0xffeef3fa),
    muted = Color(0xff526481);
Widget label(String s, [double size = 15, Color c = navy]) => txt(s, size, c);
Widget heading(String s) => Padding(
  padding: const EdgeInsets.only(bottom: 12, top: 4),
  child: label(s, 19),
);
Widget sheet(List<Widget> items, [Color color = Colors.white]) => box(
  Material(
    type: MaterialType.transparency,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: items,
    ),
  ),
  color,
);
Widget pill(String s, {bool amber = false}) => Container(
  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 9),
  decoration: BoxDecoration(
    color: amber ? const Color(0xffffedd2) : fog,
    borderRadius: BorderRadius.circular(8),
  ),
  child: label(s, 12, amber ? const Color(0xff874911) : blue),
);
Widget initials(CaseFile f) => CircleAvatar(
  backgroundColor: fog,
  foregroundColor: blue,
  child: label(f.name.substring(0, 1), 19, blue),
);
Widget content(List<Widget> items, {Key? key}) => Center(
  child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 820),
    child: ListView(
      key: key,
      padding: const EdgeInsets.all(16),
      children: items,
    ),
  ),
);
Widget metric(String value, String caption) => Expanded(
  child: Column(
    children: [
      label(value, 23, Colors.white),
      label(caption, 13, const Color(0xffc3d8fa)),
    ],
  ),
);
Widget summary(List<(String, String)> metrics) => sheet([
  Row(children: [for (final m in metrics) metric(m.$1, m.$2)]),
], navy);
List<Entry> trials(List<Entry> history) => history.expand(rows).toList();

class Clinic extends StatefulWidget {
  final Library root;
  final Account? account;
  const Clinic(this.root, {super.key, this.account});
  @override
  State<Clinic> createState() => _ClinicState();
}

class _ClinicState extends State<Clinic> {
  late final Caseload db = widget.account == null
      ? Caseload(widget.root)
      : LinkedCases(widget.root, widget.account!);
  late Future<void> ready = db.load();
  bool refreshing = false;
  void reload() {
    if (refreshing) return;
    refreshing = true;
    setState(() {
      ready = db.load().whenComplete(() {
        refreshing = false;
      });
    });
  }

  int page = 0;
  String query = '';
  bool samples = true;
  bool quiet = false;
  List<CaseFile> get files =>
      db.files.where((f) => samples || !f.sample).toList();
  @override
  void dispose() {
    for (final f in db.files) {
      if (f.lib != widget.root) f.lib.player?.dispose();
    }
    super.dispose();
  }

  Future<void> open(CaseFile f) async {
    if (widget.account != null) {
      try {
        final current = (await widget.account!.list()).where(
          (e) => e['id'] == f.id,
        );
        if (!mounted) return;
        if (current.isEmpty) {
          reload();
          return;
        }
        f = ConnectedFile(widget.account!, current.first);
      } catch (_) {
        if (mounted) reload();
        return;
      }
    }
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => Dossier(f)),
    );
    if (f is ConnectedFile) {
      await f.lib.player?.dispose();
      if (mounted) reload();
    } else if (mounted) {
      setState(() {});
    }
  }

  Future<void> add() async {
    String name = '';
    int age = 4;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => AlertDialog(
          title: label('ملف تجريبي جديد', 19),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'استخدم اسمًا مستعارًا فقط. البيانات محفوظة على هذا الجهاز.',
              ),
              TextField(
                maxLength: 22,
                decoration: const InputDecoration(labelText: 'اسم مستعار'),
                onChanged: (s) => refresh(() => name = s.trim()),
              ),
              DropdownButton<int>(
                isExpanded: true,
                value: age,
                items: [
                  for (int i = 3; i <= 5; i++)
                    DropdownMenuItem(value: i, child: Text('$i سنوات')),
                ],
                onChanged: (v) => refresh(() => age = v!),
              ),
              if (db.files.any((f) => f.name == name))
                const Text('الاسم مستخدم بالفعل'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: name.isEmpty || db.files.any((f) => f.name == name)
                  ? null
                  : () => Navigator.pop(ctx, true),
              child: const Text('إنشاء'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final f = await db.add(name, age);
      if (mounted) {
        setState(() {
          page = 0;
          query = '';
          quiet = false;
        });
        open(f);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('تعذر إنشاء الملف')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(
      scaffoldBackgroundColor: fog,
      colorScheme: Theme.of(context).colorScheme
          .copyWith(primary: blue, onSurface: navy),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: Color(0xffdce8ff),
      ),
    ),
    child: Scaffold(
      backgroundColor: fog,
      appBar: AppBar(
        backgroundColor: Colors.white,
        leading: BackButton(onPressed: () => Navigator.pop(context)),
        title: label('صدى  /  الأخصائي', 18),
        actions: [
          if (widget.account != null)
            IconButton(
              tooltip: 'تحديث الملفات',
              onPressed: reload,
              icon: const Icon(Icons.refresh),
            )
          else
            IconButton(
              tooltip: 'إضافة طفل',
              onPressed: () => ready.then((_) {
                if (mounted) add();
              }),
              icon: const Icon(Icons.person_add_alt_1_rounded, color: blue),
            ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: page,
        onDestinationSelected: (v) => setState(() {
          page = v;
          quiet = false;
          query = '';
        }),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.space_dashboard_outlined),
            label: 'النظرة العامة',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            label: 'الأطفال',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            label: 'المراجعات',
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder(
          future: ready,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(
                child: Text(
                  'تعذر تحميل الملفات. أعد المحاولة أو سجّل الدخول مجددًا.',
                ),
              );
            }
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final list = files;
            final review = list.where((f) => f.review != null).toList()
              ..sort((a, b) => a.review!.compareTo(b.review!));
            final sessions = list.expand((f) => period(f.history, 7)).toList();
            final filtered = list
                .where(
                  (f) => f.name.contains(query) && (!quiet || f.weekly == 0),
                )
                .toList();
            return content([
              Row(
                children: [
                  Expanded(
                    child: label(
                      [
                        'لوحة المتابعة',
                        'ملفات الأطفال',
                        'جدول المراجعات',
                      ][page],
                      21,
                    ),
                  ),
                  pill(widget.account == null ? 'عرض محلي' : 'مرتبط'),
                ],
              ),
              if (widget.account != null) ...[
                gap,
                if (list.isEmpty)
                  sheet([
                    const Text(
                      'لا توجد ملفات مرتبطة. ارجع إلى حسابك لقبول دعوة ولي الأمر.',
                    ),
                  ]),
              ] else
                Row(
                  children: [
                    Switch(
                      value: samples,
                      onChanged: (v) => setState(() => samples = v),
                    ),
                    const Expanded(
                      child: Text(
                        'تضمين الملفات الافتراضية في الأرقام',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              if (page == 0) ...[
                summary([
                  ('${list.length}', 'الأطفال'),
                  ('${sessions.length}', 'جلسات ٧ أيام'),
                  ('${review.where((f) => f.due).length}', 'مراجعات مستحقة'),
                ]),
                sheet([
                  heading('حجم النشاط • آخر ٧ أيام'),
                  WeekChart(sessions),
                  gap,
                  Text(
                    'أطفال لديهم جلسات خلال الفترة: ${list.where((f) => f.weekly > 0).length} من ${list.length}',
                  ),
                  if (list.any((f) => f.weekly == 0))
                    TextButton(
                      onPressed: () => setState(() {
                        page = 1;
                        quiet = true;
                      }),
                      child: const Text('عرض من لم يسجّل جلسة'),
                    ),
                ]),
                Row(
                  children: [
                    Expanded(child: heading('متابعة الأطفال')),
                    TextButton(
                      onPressed: () => setState(() => page = 1),
                      child: const Text('كل الملفات'),
                    ),
                  ],
                ),
                for (final f in list) tile(f),
              ] else if (page == 1) ...[
                TextField(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: 'ابحث بالاسم',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderSide: BorderSide.none,
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onChanged: (v) => setState(() => query = v.trim()),
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FilterChip(
                    selected: quiet,
                    label: const Text('بدون جلسات منذ ٧ أيام'),
                    onSelected: (v) => setState(() => quiet = v),
                  ),
                ),
                if (filtered.isEmpty)
                  sheet([const Text('لا توجد ملفات تطابق البحث')]),
                for (final f in filtered) tile(f),
              ] else ...[
                heading('اليوم والمواعيد الفائتة'),
                if (!review.any((f) => f.due))
                  sheet([const Text('لا توجد مراجعات مستحقة')]),
                for (final f in review.where((f) => f.due)) tile(f),
                heading('القادمة'),
                for (final f in review.where((f) => !f.due)) tile(f),
                heading('لم يُحدّد موعد'),
                for (final f in list.where((f) => f.review == null)) tile(f),
              ],
              const Text(
                'نسخة تجريبية على هذا الجهاز. لا تُدخل بيانات شخصية أو طبية حقيقية.',
                textAlign: TextAlign.center,
              ),
            ], key: ValueKey(page));
          },
        ),
      ),
    ),
  );
  Widget tile(CaseFile f) {
    final stats = Stats(trials(period(f.history, 7)));
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => open(f),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    initials(f),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          label(f.name, 17),
                          label(
                            '${f.age} سنوات • ${f is ConnectedFile
                                ? "مرتبط"
                                : f.sample
                                ? "افتراضي"
                                : "محلي"}',
                            13,
                            muted,
                          ),
                        ],
                      ),
                    ),
                    pill(
                      f.review == null ? 'بلا موعد' : shortDate(f.review!),
                      amber: f.due,
                    ),
                    const Icon(Icons.chevron_left, color: muted),
                  ],
                ),
                gap,
                Text(
                  '٧ أيام  •  ${f.weekly} من ${f.goal} جلسات  •  الاستجابة ${stats.percent}',
                ),
                const SizedBox(height: 7),
                ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: (f.weekly / f.goal).clamp(0, 1).toDouble(),
                    minHeight: 6,
                    backgroundColor: fog,
                    color: blue,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(height: 8),
                label(
                  f.history.isEmpty
                      ? 'لا توجد جلسات بعد'
                      : 'آخر جلسة  ${date(f.history.first)}',
                  13,
                  muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class WeekChart extends StatelessWidget {
  final List<Entry> sessions;
  const WeekChart(this.sessions, {super.key});
  @override
  Widget build(BuildContext context) {
    final days = [for (int i = -6; i <= 0; i++) offset(i)];
    final counts = [
      for (final d in days)
        sessions.where((s) => day(DateTime.parse(s['date'])) == d).length,
    ];
    final peak = counts.fold<int>(1, (a, b) => a > b ? a : b);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (int i = 0; i < 7; i++)
          Expanded(
            child: Column(
              children: [
                label('${counts[i]}', 14),
                const SizedBox(height: 4),
                Container(
                  width: 21,
                  height: 5 + counts[i] * 62 / peak,
                  decoration: BoxDecoration(
                    color: counts[i] == 0
                        ? fog
                        : i == 6
                        ? green
                        : blue,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 5),
                label(
                  i == 6 ? 'اليوم' : '${days[i].day}/${days[i].month}',
                  11,
                  muted,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class Dossier extends StatefulWidget {
  final CaseFile file;
  const Dossier(this.file, {super.key});
  @override
  State<Dossier> createState() => _DossierState();
}

class _DossierState extends State<Dossier> {
  CaseFile get f => widget.file;
  int days = 7;
  int section = 0;
  bool saving = false;
  late int goal = f.goal;
  late DateTime? review = f.review;
  late Set<String> sounds = f.plan.toSet();
  final note = TextEditingController();
  Timer? watch;
  bool checking = false;
  @override
  void initState() {
    super.initState();
    final file = f;
    if (file is ConnectedFile) {
      watch = Timer.periodic(const Duration(seconds: 15), (_) async {
        if (checking || saving || !mounted) return;
        checking = true;
        try {
          final result = await file.account.list();
          if (!mounted) return;
          final current = result.where((e) => e['id'] == file.id);
          if (current.isEmpty) {
            throw StateError('revoked');
          }
          final fresh = (current.first['sessions'] as List).cast<Entry>();
          if (!saving && fresh.length > file.history.length) {
            setState(() {
              file.history
                ..clear()
                ..addAll(fresh);
            });
          }
        } catch (_) {
          if (mounted) {
            watch?.cancel();
            final route = ModalRoute.of(context);
            Navigator.of(context).popUntil((r) => r == route);
            if (mounted) {
              Navigator.pop(context);
            }
          }
        } finally {
          checking = false;
        }
      });
    }
  }

  @override
  void dispose() {
    watch?.cancel();
    note.dispose();
    super.dispose();
  }

  void show(String s) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(s)));
  }

  Future<void> update(Entry fields) async {
    if (saving) return;
    setState(() => saving = true);
    try {
      await f.update(fields);
      if (mounted) {
        if (fields.containsKey('notes')) note.clear();
        show('تم الحفظ في ملف ${f.name}');
      }
    } catch (_) {
      if (mounted) show('تعذّر الحفظ. حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> runSession() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => Session(f.lib, f.plan, 'الأخصائي', childName: f.name),
      ),
    );
    if (mounted && saved == true) {
      setState(() {
        section = 1;
        days = 7;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final history = period(f.history, days);
    final all = trials(history);
    final stats = Stats(all);
    final progress = Journey(f.history);
    final changed =
        goal != f.goal ||
        review != f.review ||
        sounds.join('|') != f.plan.join('|');
    return Scaffold(
      backgroundColor: fog,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: label('ملف ${f.name}', 18),
        actions: [
          IconButton(
            tooltip: 'نسخ تقرير الفترة',
            icon: const Icon(Icons.copy_all_outlined),
            onPressed: () async {
              await Clipboard.setData(
                ClipboardData(
                  text: [
                    'صدى • ملف تجريبي • ${f.name} • ${f.age} سنوات',
                    days == 0 ? 'كل الفترات' : 'آخر $days يومًا',
                    'الجلسات ${history.length} • المحاولات ${all.length}',
                    'الاستجابة ${stats.percent} من ${stats.valid} محاولة مؤكدة',
                    for (int i = 0; i < 4; i++)
                      '${answers[i]}: ${stats.counts[i]}',
                    for (final id in all.map((r) => r['id']).toSet())
                      '${title(id)}: ${Stats(all.where((r) => r['id'] == id)).percent}',
                    'ملاحظات تجريبية لا تمثل تقييمًا طبيًا',
                  ].join('\n'),
                ),
              );
              if (mounted) show('تم نسخ تقرير الفترة');
            },
          ),
        ],
      ),
      body: SafeArea(
        child: content([
          sheet([
            Row(
              children: [
                initials(f),
                const SizedBox(width: 10),
                Expanded(
                  child: label('${f.name} • ${f.age} سنوات', 17, Colors.white),
                ),
                pill(
                  f is ConnectedFile
                      ? 'مرتبط'
                      : f.sample
                      ? 'افتراضي'
                      : 'محلي',
                ),
              ],
            ),
            gap,
            label(
              'هدف ٧ أيام   ${f.weekly} / ${f.goal} جلسات',
              14,
              Colors.white,
            ),
            label(
              f.review == null
                  ? 'المراجعة غير محددة'
                  : 'موعد المراجعة   ${shortDate(f.review!)}',
              14,
              Colors.white,
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: saving || changed ? null : runSession,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: navy,
                disabledBackgroundColor: Colors.white70,
                disabledForegroundColor: navy,
              ),
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(
                changed
                    ? 'احفظ الخطة أولًا'
                    : 'بدء جلسة • ${f.plan.length} أصوات',
              ),
            ),
          ], navy),
          Wrap(
            spacing: 6,
            children: [
              for (final (i, t) in [
                'الأداء',
                'الجلسات',
                'الخطة',
                'ملاحظات',
              ].indexed)
                ChoiceChip(
                  showCheckmark: false,
                  padding: EdgeInsets.zero,
                  labelPadding: const EdgeInsets.symmetric(horizontal: 9),
                  label: label(t, 14),
                  selected: section == i,
                  onSelected: (_) => setState(() => section = i),
                ),
            ],
          ),
          gap,
          if (section < 2) ...[
            Row(
              children: [
                Expanded(child: label('فترة التقرير')),
                DropdownButton<int>(
                  value: days,
                  items: [
                    for (final v in [7, 30, 0])
                      DropdownMenuItem(
                        value: v,
                        child: Text(v == 0 ? 'كل الفترات' : 'آخر $v يومًا'),
                      ),
                  ],
                  onChanged: (v) => setState(() => days = v!),
                ),
              ],
            ),
            if (history.isEmpty)
              sheet([
                const Text(
                  'لا توجد جلسات في الفترة المحددة. جرّب تغيير الفترة أو ابدأ جلسة.',
                ),
              ])
            else if (section == 0) ...[
              summary([
                ('${history.length}', 'جلسات'),
                ('${all.length}', 'محاولات'),
                (stats.percent, 'استجابة'),
              ]),
              sheet([
                heading('تفاصيل المحاولات'),
                for (int i = 0; i < 4; i++)
                  Row(
                    children: [
                      Expanded(child: Text(answers[i])),
                      label('${stats.counts[i]}'),
                    ],
                  ),
                gap,
                Text(
                  'النسبة من ${stats.valid} محاولة مؤكدة فقط. الشرطة تعني عدم كفاية البيانات.',
                ),
              ]),
              if (history.length > 1) sheet([RecentSessions(history)]),
              sheet([
                heading('حسب مجموعة الصوت'),
                for (final g in all.map((r) => category(r['id'])).toSet())
                  line(groups[g].$1, all.where((r) => category(r['id']) == g)),
                heading('حسب التسجيل'),
                for (final id in all.map((r) => r['id']).toSet())
                  line(title(id), all.where((r) => r['id'] == id)),
              ]),
            ] else ...[
              for (final s in history)
                Card(
                  color: Colors.white,
                  elevation: 0,
                  child: ExpansionTile(
                    title: label(date(s)),
                    subtitle: Text(
                      "${s['role']} • ${Stats(rows(s)).percent} • ${s['stage'] == null ? 'جلسة حرّة' : stageName(s['stage'])}",
                    ),
                    children: [
                      if ((s['note'] ?? '') != '')
                        ListTile(title: Text(s['note'])),
                      for (final r in rows(s))
                        ListTile(
                          title: Text(title(r['id'])),
                          subtitle: Text(answers[r['answer']]),
                        ),
                    ],
                  ),
                ),
            ],
            if (section == 0)
              sheet([
                heading('الإنجازات • كل الفترات'),
                Text(
                  '${progress.won.length} مراحل   •   ${progress.stars} نجمة   •   ${progress.medals} أوسمة',
                ),
                const Text('المكافآت للمشاركة ولا تقيس الاستجابة السمعية.'),
              ]),
          ] else if (section == 2) ...[
            sheet([
              heading('خطة الجلسات'),
              const Text(
                'هدف متابعة يختاره الأخصائي لكل ٧ أيام. القيمة الأولية للعرض فقط.',
              ),
              DropdownButton<int>(
                isExpanded: true,
                value: goal,
                items: [
                  for (int i = 1; i <= 7; i++)
                    DropdownMenuItem(
                      value: i,
                      child: Text('عدد الجلسات المستهدف: $i'),
                    ),
                ],
                onChanged: saving ? null : (v) => setState(() => goal = v!),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('تاريخ المراجعة'),
                subtitle: Text(
                  review == null ? 'اختيار موعد' : shortDate(review!),
                ),
                trailing: const Icon(Icons.calendar_month),
                onTap: saving
                    ? null
                    : () async {
                        final d = await showDatePicker(
                          context: context,
                          initialDate: review == null || review!.isBefore(today)
                              ? today
                              : review!,
                          firstDate: today,
                          lastDate: offset(3650),
                        );
                        if (mounted && d != null) setState(() => review = d);
                      },
              ),
              if (review != null)
                TextButton(
                  onPressed: saving
                      ? null
                      : () => setState(() => review = null),
                  child: const Text('إزالة الموعد'),
                ),
              heading('أصوات الجلسة'),
              for (final id in f.lib.sounds)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(title(id)),
                  subtitle: Text(demo.contains(id) ? 'مولّد للتجربة' : id),
                  value: sounds.contains(id),
                  onChanged: saving
                      ? null
                      : (_) => setState(() {
                          if (!sounds.remove(id)) sounds.add(id);
                        }),
                ),
              FilledButton(
                onPressed: saving || sounds.isEmpty
                    ? null
                    : () => update({
                        'goal': goal,
                        'review': review?.toIso8601String(),
                        'plan': sounds.toList(),
                      }),
                child: const Text('حفظ الخطة'),
              ),
              if (changed)
                TextButton(
                  onPressed: saving
                      ? null
                      : () => setState(() {
                          goal = f.goal;
                          review = f.review;
                          sounds = f.plan.toSet();
                        }),
                  child: const Text('تجاهل التعديلات'),
                ),
            ]),
          ] else ...[
            sheet([
              heading('ملاحظة خاصة بالأخصائي'),
              TextField(
                controller: note,
                enabled: !saving,
                maxLength: 350,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'ملاحظات تجريبية بدون بيانات شخصية',
                  border: OutlineInputBorder(),
                ),
              ),
              FilledButton(
                onPressed: saving
                    ? null
                    : () {
                        if (note.text.trim().isEmpty) {
                          show('اكتب الملاحظة أولًا');
                          return;
                        }
                        update({
                          'notes': [
                            {
                              'date': DateTime.now().toIso8601String(),
                              'body': note.text.trim(),
                            },
                            ...f.notes,
                          ],
                        });
                      },
                child: const Text('حفظ الملاحظة'),
              ),
            ]),
            for (final m in f.notes)
              sheet([label('الأخصائي • ${date(m)}'), Text(m['body'])]),
            heading('ملاحظات الجلسات'),
            if (!f.history.any((s) => (s['note'] ?? '') != ''))
              const Text('لم تُضف ملاحظات للجلسات.'),
            for (final s in f.history)
              if ((s['note'] ?? '') != '')
                sheet([label("${s['role']} • ${date(s)}"), Text(s['note'])]),
          ],
          const Text(
            'للعرض مع البالغين فقط • المحتوى الصوتي غير معاير',
            textAlign: TextAlign.center,
          ),
        ], key: ValueKey(section)),
      ),
    );
  }

  Widget line(String name, Iterable<Entry> data) {
    final stats = Stats(data);
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Text(name)),
            label(
              '${stats.counts[0]}/${stats.valid}   •   ${stats.percent}',
              14,
            ),
          ],
        ),
        const SizedBox(height: 5),
        LinearProgressIndicator(
          value: stats.valid == 0 ? 0 : stats.counts[0] / stats.valid,
          backgroundColor: fog,
          minHeight: 7,
          color: blue,
          borderRadius: BorderRadius.circular(8),
        ),
        gap,
      ],
    );
  }
}
