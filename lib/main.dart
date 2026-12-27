import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/storage.dart';
import 'data/store.dart';
import 'services/notifications.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await FileStorage.open();
  final store = AppStore(storage: storage);
  await store.load();
  final scheduler = NotificationService();
  await scheduler.init();
  runApp(MzakertyApp(store: store, scheduler: scheduler));
}
