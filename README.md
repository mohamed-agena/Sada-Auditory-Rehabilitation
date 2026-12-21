# صدى | Sada

[![Sada checks](https://github.com/mohamed-agena/Sada-Auditory-Rehabilitation/actions/workflows/ci.yml/badge.svg)](https://github.com/mohamed-agena/Sada-Auditory-Rehabilitation/actions/workflows/ci.yml)
[**v0.1.0 · Local preview**](https://github.com/mohamed-agena/Sada-Auditory-Rehabilitation/releases/tag/v0.1.0)

[التشغيل](#setup) · [English overview](#what-the-prototype-does) · [خطة التطوير / Roadmap](ROADMAP.md) · [المساهمة / Contributing](CONTRIBUTING.md) · [الإصدارات / Changelog](CHANGELOG.md)

**تطبيق عربي لتجربة أنشطة الاكتشاف السمعي مع الأسرة والأخصائي**

**Arabic auditory detection practice for families and specialists**

Flutter Web · Dart · Flask · SQLite · Local prototype

صُمّم صدى لاستكشاف طريقة متابعة استجابة الأطفال زارعي القوقعة في سن ٣ إلى ٥ سنوات قبل اكتساب الكلام. يشغّل المرافق صوتًا والشاشة بعيدة عن نظر الطفل، ويسجّل ما لاحظه، ثم يعرض لعبة قصيرة. يحصل الطفل على المكافأة عند إكمال النشاط مهما كانت الاستجابة.

> **للعرض مع البالغين فقط.** استخدم أسماء مستعارة وبيانات وهمية. الأصوات المرفقة مولّدة وغير معايرة. الأرقام تلخّص ملاحظات المرافق ولا تقدّم تشخيصًا أو قياسًا للسمع.

<p align="center">
  <img src="docs/screenshots/worlds.png" width="30%" alt="خريطة المغامرات في صدى">
  <img src="docs/screenshots/flower1.png" width="30%" alt="لعبة حديقة الورد بعد تسجيل الملاحظة">
  <img src="docs/screenshots/profile.png" width="30%" alt="ملف افتراضي في لوحة الأخصائي">
</p>

## رحلة الجلسة

| ١. الاستماع | ٢. الملاحظة | ٣. المكافأة | ٤. المتابعة |
| --- | --- | --- | --- |
| شغّل الصوت بعيدًا عن نظر الطفل | سجّل استجابة أو عدم استجابة أو ملاحظة غير مؤكدة | أكمل اللعبة بغض النظر عن النتيجة | راجع عدد المحاولات المؤكدة قبل قراءة النسبة |

لو سجّلت استجابة مرة وعدم استجابة مرة وملاحظة غير مؤكدة مرة، تظهر النسبة ٥٠٪ من محاولتين مؤكدتين. تظهر شرطة لو مفيش محاولات مؤكدة.

## جرّب صدى

بعد [تجهيز المشروع](#setup)، اختر «استكشاف الديمو دون حساب» لتجربة الألعاب والتقارير. لتجربة المشاركة، افتح التطبيق في تبويبين على اللاب نفسه وأنشئ حساب أخصائي وحساب ولي أمر. أضف طفلًا من حساب ولي الأمر، وحدد اسم مستخدم الأخصائي، ثم أدخل رمز الدعوة في حسابه خلال ١٥ دقيقة.

تجد في [الدليل العربي](sada/README.md) خطوات المعاينة داخل VS Code وتخصيص خطة الجلسات وإلغاء الربط. يحتوي [جدول التسجيلات](outputs/sound-library.csv) على أسماء مقترحة وحقول لتوثيق المصادر والتراخيص.

## What the prototype does

Sada explores how an adult can record a young cochlear implant user's response to sound without asking the child to speak or identify the sound source. All screenshots show fictional data. Use the prototype with adults and synthetic records only. The generated sounds are uncalibrated and the app has not been clinically validated.

| Area | Available today |
| --- | --- |
| Practice | Six generated clips, local audio import and adult-recorded observations |
| Games | Three worlds, nine stages and participation rewards |
| Reports | Session history, counts and response rates by recording or category |
| Family accounts | Separate child profiles, single-use invitations and revocation |
| Specialist accounts | Linked profiles, practice plans, review dates and private notes |

The response rate uses confirmed observations only. For example, one observed response, one absence of response and one uncertain observation produce 50% from two confirmed trials. An empty denominator displays a dash.

<a id="setup"></a>
## Local setup

للتشغيل على ويندوز، ثبّت Flutter 3.47.8 وPython 3.11 أو أحدث. افتح PowerShell من المجلد الرئيسي ونفّذ الأوامر التالية، ثم افتح [معاينة الهاتف](http://127.0.0.1:8789/phone.html). اترك نافذة التشغيل مفتوحة.

The verified target is Flutter Web on Windows. Use a Flutter SDK with Dart 3.13.7 or a compatible newer Dart 3 release, Python 3.11+ and a modern browser. Run these PowerShell commands **from the repository root** after cloning.

```powershell
cd sada
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r server/requirements.txt
flutter pub get
flutter build web --no-web-resources-cdn --no-wasm-dry-run --no-tree-shake-icons
.\.venv\Scripts\python.exe server/app.py
```

Open [the phone preview](http://127.0.0.1:8789/phone.html) or [the full browser view](http://127.0.0.1:8789/). Keep the terminal running. If the account service is already running, use the links directly. Rebuild after changing Dart code. For live development, open the inner `sada` folder in VS Code and use Flutter Phone Preview on port 8767 with the API running.

## Data and access

- The server listens on the loopback interface. Registered accounts require the local service. The separate demo stores its progress in the browser.
- On Windows the SQLite database lives under `%LOCALAPPDATA%\SadaLocal`. Imported audio stays in the browser. Session records can include filenames and notes.
- A parent grants one specialist access per child. The specialist sees prior and future sessions while linked. Revocation prevents subsequent access but cannot recall copied reports.
- Registration is self-service. Professional identity checks and password recovery are pending. Do not expose the local server to the internet or store real health information.

## Checks

Run from `sada` with the same environment used for setup.

```powershell
dart analyze lib test
flutter test
.\.venv\Scripts\python.exe -m unittest discover -s server
```

## Development · التطوير

See the [roadmap](ROADMAP.md) for review milestones and the [contribution guide](CONTRIBUTING.md) to report a problem or propose a change. GitHub Actions runs the account tests, Dart analysis, Flutter tests and a web build on pull requests and pushes to main.

| Path | Purpose |
| --- | --- |
| [sada/lib](sada/lib) | Arabic interface, activities, reports and local state |
| [sada/server](sada/server) | Local Flask API and SQLite account storage |
| [sada/test](sada/test) | Flutter regression tests |
| [outputs/sound-library.csv](outputs/sound-library.csv) | Planning sheet for audio sources and licensing |

## Licensing · الترخيص

كود صدى متاح بموجب [ترخيص MIT](LICENSE).

Sada source code is available under the [MIT License](LICENSE). The bundled Tajawal font is distributed under the [SIL Open Font License](sada/assets/fonts/OFL.txt). Third-party packages retain their own licenses.
