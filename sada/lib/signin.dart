part of 'main.dart';

class SignIn extends StatefulWidget {
  final Library demoLib;
  const SignIn(this.demoLib, {super.key});
  @override
  State<SignIn> createState() => _SignInState();
}

class _SignInState extends State<SignIn> {
  final name = TextEditingController(), password = TextEditingController();
  bool register = false, parent = true, busy = false, hidden = true;
  String error = '';
  @override
  void dispose() {
    name.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = '';
    });
    final account = Account();
    try {
      await account.sign(
        name.text.trim(),
        password.text,
        register ? (parent ? 'parent' : 'specialist') : null,
      );
      password.clear();
      if (!mounted) return;
      setState(() {
        register = false;
        hidden = true;
      });
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => Family(account, widget.demoLib)),
      );
      if (mounted) {
        name.clear();
        parent = true;
      }
      if (account.token.isNotEmpty) {
        try {
          await account.call('logout');
        } catch (_) {
          error = 'خرجت محليًا. لم يؤكد الخادم إنهاء الجلسة.';
        }
        account.token = '';
      }
    } catch (e) {
      error = e.toString();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                sheet([
                  wave(),
                  gap,
                  Center(child: txt('صدى', 30, Colors.white)),
                  Center(
                    child: txt('رحلة الاستماع بين البيت والعيادة', 15, mint),
                  ),
                ], ink),
                sheet([
                  txt(register ? 'إنشاء حساب' : 'تسجيل الدخول', 23),
                  gap,
                  if (register) ...[
                    SegmentedButton<bool>(
                      selected: {parent},
                      segments: const [
                        ButtonSegment(value: true, label: Text('ولي الأمر')),
                        ButtonSegment(value: false, label: Text('الأخصائي')),
                      ],
                      onSelectionChanged: busy
                          ? null
                          : (v) => setState(() => parent = v.single),
                    ),
                    gap,
                  ],
                  TextField(
                    controller: name,
                    enabled: !busy,
                    textDirection: TextDirection.ltr,
                    autocorrect: false,
                    decoration: const InputDecoration(
                      labelText: 'اسم المستخدم',
                      hintText: 'sada_user',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (register)
                    const Text('٣ إلى ٣٢ حرفًا إنجليزيًا أو رقمًا أو _'),
                  gap,
                  TextField(
                    controller: password,
                    enabled: !busy,
                    obscureText: hidden,
                    autocorrect: false,
                    enableSuggestions: false,
                    textDirection: TextDirection.ltr,
                    onSubmitted: (_) => submit(),
                    decoration: InputDecoration(
                      labelText: 'كلمة المرور',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => hidden = !hidden),
                        icon: Icon(
                          hidden
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  if (register)
                    const Text(
                      '١٢ حرفًا على الأقل. استخدم كلمة مرور خاصة بالتجربة.',
                    ),
                  if (error.isNotEmpty)
                    Text(error, style: const TextStyle(color: Colors.red)),
                  gap,
                  FilledButton(
                    onPressed: busy ? null : submit,
                    child: Text(
                      busy
                          ? 'جارٍ الاتصال…'
                          : register
                          ? 'إنشاء الحساب'
                          : 'دخول',
                    ),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => setState(() {
                            register = !register;
                            parent = true;
                            name.clear();
                            error = '';
                            password.clear();
                          }),
                    child: Text(
                      register ? 'لدي حساب • تسجيل الدخول' : 'إنشاء حساب جديد',
                    ),
                  ),
                ]),
                const Text(
                  'خادم محلي للتجربة فقط. استخدم أسماء مستعارة وبيانات غير حقيقية.',
                  textAlign: TextAlign.center,
                ),
                TextButton(
                  onPressed: busy
                      ? null
                      : () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => Home(widget.demoLib),
                          ),
                        ),
                  child: const Text('استكشاف الديمو دون حساب'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class Family extends StatefulWidget {
  final Account account;
  final Library root;
  const Family(this.account, this.root, {super.key});
  @override
  State<Family> createState() => _FamilyState();
}

class _FamilyState extends State<Family> {
  Account get api => widget.account;
  List<Entry> files = [];
  bool busy = true;
  String error = '';
  @override
  void initState() {
    super.initState();
    refresh();
  }

  void msg(String s) {
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(s)));
    }
  }

  Future<void> refresh() async {
    if (!mounted) return;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      files = await api.list();
    } catch (e) {
      error = e.toString();
      files = [];
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> exit() async {
    try {
      await api.call('logout');
    } catch (_) {
      msg('تم الخروج محليًا. تعذّر تأكيد إلغاء الجلسة على الخادم.');
    }
    api.token = '';
    if (mounted) Navigator.pop(context);
  }

  Future<void> form(String action, [Entry? child]) async {
    final create = action == 'create',
        invite = action == 'invite',
        revoke = action == 'revoke';
    final text = create
        ? 'إضافة طفل'
        : invite
        ? 'دعوة أخصائي'
        : revoke
        ? 'إلغاء المشاركة'
        : 'قبول دعوة';
    int age = 4;
    String input = '';
    final agree = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          title: txt(text, 20),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  create
                      ? 'استخدم اسمًا مستعارًا للتجربة.'
                      : invite
                      ? 'تحقق من هوية الأخصائي بنفسك. بعد قبول الدعوة سيرى سجل ${child!['name']} السابق والجديد وملاحظات الجلسات، ويمكنه حفظ جلسات وتعديل الخطة. إصدار رمز جديد يلغي القديم.'
                      : revoke
                      ? 'سيُلغى الوصول والدعوات المعلقة لملف ${child!['name']}. ستبقى الجلسات محفوظة.'
                      : 'أدخل رمز الدعوة الذي وصلك من ولي الأمر.',
                ),
                if (!revoke)
                  TextField(
                    autofocus: true,
                    onChanged: (s) => update(() => input = s.trim()),
                    textDirection: create
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                    maxLength: create ? 22 : 32,
                    decoration: InputDecoration(
                      labelText: create
                          ? 'اسم الطفل المستعار'
                          : invite
                          ? 'اسم مستخدم الأخصائي'
                          : 'رمز الدعوة',
                    ),
                  ),
                if (create)
                  DropdownButton<int>(
                    isExpanded: true,
                    value: age,
                    items: [
                      for (int i = 3; i <= 5; i++)
                        DropdownMenuItem(value: i, child: Text('$i سنوات')),
                    ],
                    onChanged: (v) => update(() => age = v!),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('رجوع'),
            ),
            FilledButton(
              onPressed: !revoke && input.isEmpty
                  ? null
                  : () => Navigator.pop(ctx, true),
              child: Text(text),
            ),
          ],
        ),
      ),
    );
    if (!mounted || agree != true) return;
    setState(() => busy = true);
    try {
      final reply = await api.call(action, {
        'name': input,
        'age': age,
        'code': input,
        'id': child?['id'],
      });
      if (invite && mounted) {
        final code = reply['code'] as String;
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: txt('رمز الربط', 20),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'خاص بحساب $input • صالح لمرة واحدة لمدة ١٥ دقيقة. شاركه مع الأخصائي مباشرة.',
                ),
                gap,
                SelectableText(
                  code,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                TextButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: code));
                    msg('تم نسخ الرمز');
                  },
                  icon: const Icon(Icons.copy),
                  label: const Text('نسخ الرمز'),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('تم'),
              ),
            ],
          ),
        );
      }
      await refresh();
    } catch (e) {
      msg(e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> child(Entry profile) async {
    setState(() => busy = true);
    try {
      final lib = ConnectedLibrary(api, profile);
      await lib.load();
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => Home(lib, profile: profile)),
      );
      await refresh();
    } catch (_) {
      msg('تعذّر فتح الملف');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> clinic() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => Clinic(widget.root, account: api)),
    );
    await refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      automaticallyImplyLeading: false,
      title: txt(api.parent ? 'حساب ولي الأمر' : 'حساب الأخصائي', 19),
      actions: [
        IconButton(
          tooltip: 'تحديث',
          onPressed: busy ? null : refresh,
          icon: const Icon(Icons.refresh),
        ),
        IconButton(
          tooltip: 'خروج',
          onPressed: exit,
          icon: const Icon(Icons.logout),
        ),
      ],
    ),
    body: SafeArea(
      child: content([
        sheet([
          txt('@${api.name}', 22, Colors.white),
          txt(
            api.parent
                ? 'ملفات الأطفال والمشاركة'
                : 'ملفات مرتبطة: ${files.length}',
            15,
            mint,
          ),
          gap,
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: gold,
              foregroundColor: ink,
            ),
            onPressed: busy
                ? null
                : () => form(api.parent ? 'create' : 'accept'),
            icon: Icon(api.parent ? Icons.person_add_alt : Icons.link),
            label: Text(api.parent ? 'إضافة طفل' : 'قبول دعوة'),
          ),
        ], api.parent ? ink : navy),
        if (busy) const LinearProgressIndicator(),
        if (error.isNotEmpty)
          Text(error, style: const TextStyle(color: Colors.red)),
        if (!api.parent) ...[
          FilledButton(
            onPressed: busy ? null : clinic,
            child: const Text('فتح لوحة المتابعة'),
          ),
          gap,
          const Text(
            'أعطِ ولي الأمر اسم المستخدم الظاهر بالأعلى، ثم أدخل الرمز من «قبول دعوة».',
          ),
        ],
        if (files.isEmpty && !busy && error.isEmpty)
          heading(
            api.parent
                ? 'أضف أول طفل لبدء التدريب.'
                : 'لا توجد ملفات مرتبطة بعد.',
          ),
        for (final f in files)
          sheet([
            Row(
              children: [
                Expanded(child: txt(f['name'], 21)),
                pill("${f['age']} سنوات"),
              ],
            ),
            Text("الجلسات: ${f['sessions'].length}"),
            if (api.parent) ...[
              if (f['goal'] != null)
                Text("خطة الأخصائي: ${f['goal']} جلسات كل ٧ أيام"),
              if (f['review'] != null)
                Text("المراجعة: ${shortDate(DateTime.parse(f['review']))}"),
              gap,
              FilledButton(
                onPressed: busy ? null : () => child(f),
                child: const Text('فتح التدريب والتقارير'),
              ),
              gap,
              Text(
                f['linked'] != null
                    ? "مرتبط مع ${f['linked']}"
                    : f['pending'] != null
                    ? "بانتظار قبول ${f['pending']}"
                    : "لم تتم المشاركة",
              ),
              if (f['linked'] == null)
                OutlinedButton(
                  onPressed: busy ? null : () => form('invite', f),
                  child: Text(
                    f['pending'] == null ? 'ربط بأخصائي' : 'إصدار دعوة جديدة',
                  ),
                ),
              if (f['linked'] != null || f['pending'] != null)
                TextButton(
                  onPressed: busy ? null : () => form('revoke', f),
                  child: const Text('إلغاء المشاركة'),
                ),
            ],
          ]),
        const Text(
          'البيانات على هذا اللاب. حدّث الصفحة من زر التحديث لمراجعة التغييرات. ملفات الصوت المستوردة تظل في متصفحك.',
        ),
      ]),
    ),
  );
}
