# مذاكرتي (Mzakerty) — portfolio app note

**What it does.** A study planner in Arabic, RTL throughout. Four tabs: Today (النهاردة)
with your overall topic-completion percentage, today's lectures and today's tasks;
Schedule (الجدول) with the week laid out day by day, each lecture carrying its subject,
start and end time, hall and note; Progress (التقدم) with minutes studied today and this
week, a day streak, seven-day bars, minutes per subject and a completion percentage for
every subject; and Settings (الإعدادات). A study timer runs focus and break lengths you
pick, can be tagged to a subject, saves each finished session and notifies you when it
ends. Lecture reminders fire a chosen number of minutes before each lecture, and the
whole dataset can be exported to a JSON file and restored from one, with a preview of
what the file holds before it replaces anything. Light, dark or system theme, teal
accent #0E7C86. Everything lives in one local JSON file, with no backend and no network.

**Stack.** Flutter 3.50 / Dart 3.14, Material 3 (`material_ui`), ChangeNotifier state
(no state package), a JSON document written atomically to the app support directory
through `path_provider`, `flutter_local_notifications` with `timezone` and
`flutter_timezone` for lecture reminders and the timer alarm, `file_picker` for backup
files, Cairo bundled as the UI font, the seven-day bars drawn with plain widgets.
Unit tests cover the store, stats, timer engine and backup format; golden tests render
the screens.

**How to run.** Open the folder in Android Studio (or `flutter pub get` then
`flutter run`). Run the tests with `flutter test`.

**نبذة للعرض.** تطبيق مذاكرة بالعربي: جدول محاضراتك الأسبوعي بالمواعيد والقاعات، مهامك
اليومية، مؤقت مذاكرة بفترات تركيز وراحة بيسجل كل جلسة على المادة اللي تختارها، تنبيه
قبل كل محاضرة بالمدة اللي تحددها، وشاشة تقدم فيها دقايق مذاكرتك النهاردة والأسبوع وسلسلة
الأيام ونسبة إنجاز كل مادة. وبياناتك تتاخد نسخة احتياطية في ملف وترجعها في أي وقت،
وكله محفوظ على الجهاز بدون إنترنت.
