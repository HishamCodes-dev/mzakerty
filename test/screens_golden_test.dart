import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mzakerty/app.dart';
import 'package:mzakerty/clock.dart';
import 'package:mzakerty/data/storage.dart';
import 'package:mzakerty/data/store.dart';
import 'package:mzakerty/models.dart';

Future<void> loadCairo() async {
  final loader = FontLoader('Cairo');
  for (final weight in ['Regular', 'SemiBold', 'Bold', 'Black']) {
    loader.addFont(rootBundle.load('assets/fonts/Cairo-$weight.ttf'));
  }
  await loader.load();

  // The test renderer has no Material Icons font unless we hand it one.
  const iconPath =
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
  final iconFile = File(iconPath);
  if (iconFile.existsSync()) {
    final bytes = iconFile.readAsBytesSync();
    final icons = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await icons.load();
  }
}

final fixedNow = DateTime(2026, 12, 24, 10, 30); // Thursday

AppData fullData() => AppData(
  subjects: [
    Subject(id: 's1', name: 'تحليل عددي'),
    Subject(id: 's2', name: 'شبكات الحاسبات'),
    Subject(id: 's3', name: 'بحوث العمليات'),
  ],
  lectures: [
    Lecture(
      id: 'l1',
      subjectId: 's1',
      day: 4,
      startMin: 8 * 60,
      endMin: 9 * 60 + 30,
      hall: 'قاعة 3',
      note: 'معانا الشيت',
    ),
    Lecture(
      id: 'l2',
      subjectId: 's2',
      day: 4,
      startMin: 11 * 60,
      endMin: 12 * 60 + 30,
      hall: 'معمل 2',
    ),
    Lecture(
      id: 'l3',
      subjectId: 's3',
      day: 0,
      startMin: 9 * 60,
      endMin: 10 * 60,
      hall: 'قاعة 7',
    ),
    Lecture(
      id: 'l4',
      subjectId: 's2',
      day: 2,
      startMin: 14 * 60,
      endMin: 15 * 60 + 30,
      hall: 'قاعة 1',
    ),
  ],
  tasks: [
    Task(
      id: 'k1',
      title: 'أسلّم شيت التحليل',
      dueDate: DateTime(2026, 12, 24),
    ),
    Task(
      id: 'k2',
      title: 'أراجع الفصل التالت',
      dueDate: DateTime(2026, 12, 24),
      done: true,
    ),
  ],
  topics: [
    Topic(id: 't1', subjectId: 's1', title: 'الاشتقاق العددي', done: true),
    Topic(id: 't2', subjectId: 's1', title: 'التكامل العددي'),
    Topic(
      id: 't3',
      subjectId: 's1',
      title: 'حل المعادلات',
      dueDate: DateTime(2026, 12, 30),
    ),
    Topic(id: 't4', subjectId: 's2', title: 'طبقة الـ TCP', done: true),
    Topic(id: 't5', subjectId: 's2', title: 'التوجيه'),
    Topic(id: 't6', subjectId: 's3', title: 'طريقة السمبلكس'),
  ],
  sessions: [
    StudySession(
      id: 'x1',
      minutes: 25,
      endedAt: DateTime(2026, 12, 24, 9, 10),
      subjectId: 's1',
    ),
    StudySession(
      id: 'x2',
      minutes: 50,
      endedAt: DateTime(2026, 12, 23, 20),
      subjectId: 's2',
    ),
    StudySession(
      id: 'x3',
      minutes: 30,
      endedAt: DateTime(2026, 12, 22, 19),
      subjectId: 's1',
    ),
    StudySession(
      id: 'x4',
      minutes: 40,
      endedAt: DateTime(2026, 12, 20, 18),
      subjectId: 's3',
    ),
  ],
  settings: Settings(themeMode: 'light'),
);

Future<AppStore> storeWith(AppData data) async {
  final store = AppStore(
    storage: MemoryStorage(),
    clock: FixedClock(fixedNow),
  );
  await store.load();
  await store.replaceAll(data);
  return store;
}

Future<void> pumpApp(WidgetTester tester, AppStore store) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    buildTestApp(store: store, clock: FixedClock(fixedNow)),
  );
  await tester.pumpAndSettle();
}

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadCairo);

  testWidgets('today with data, light', (tester) async {
    await pumpApp(tester, await storeWith(fullData()));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/01_today_light.png'),
    );
  });

  testWidgets('today empty, light', (tester) async {
    await pumpApp(tester, await storeWith(AppData()));
    expect(find.text('مفيش محاضرات النهاردة'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/02_today_empty.png'),
    );
  });

  testWidgets('schedule, light', (tester) async {
    await pumpApp(tester, await storeWith(fullData()));
    await openTab(tester, 'الجدول');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/03_schedule_light.png'),
    );
  });

  testWidgets('progress, light', (tester) async {
    await pumpApp(tester, await storeWith(fullData()));
    await openTab(tester, 'التقدم');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/04_progress_light.png'),
    );
  });

  testWidgets('settings, light', (tester) async {
    await pumpApp(tester, await storeWith(fullData()));
    await openTab(tester, 'الإعدادات');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/05_settings_light.png'),
    );
  });

  testWidgets('timer, light', (tester) async {
    await pumpApp(tester, await storeWith(fullData()));
    await tester.tap(find.byTooltip('مؤقت المذاكرة'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/06_timer_light.png'),
    );
  });

  testWidgets('today, dark', (tester) async {
    final data = fullData();
    data.settings.themeMode = 'dark';
    await pumpApp(tester, await storeWith(data));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/07_today_dark.png'),
    );
  });

  testWidgets('progress, dark', (tester) async {
    final data = fullData();
    data.settings.themeMode = 'dark';
    await pumpApp(tester, await storeWith(data));
    await openTab(tester, 'التقدم');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/08_progress_dark.png'),
    );
  });

  testWidgets('settings, dark', (tester) async {
    final data = fullData();
    data.settings.themeMode = 'dark';
    await pumpApp(tester, await storeWith(data));
    await openTab(tester, 'الإعدادات');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/09_settings_dark.png'),
    );
  });
}
