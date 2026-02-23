import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:workmanager/workmanager.dart';

import 'firebase_options.dart';
import 'core/database/database_provider.dart';
import 'core/sync/sync_service.dart';
import 'core/sync/background_sync.dart';
import 'core/notifications/notification_service.dart';
import 'features/chat/data/repositories/chat_repository_impl.dart';
import 'features/chat/presentation/pages/chat_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await Workmanager().initialize(
    callbackDispatcher,
    isInDebugMode: true,
  );

  await Workmanager().cancelAll();

  await Workmanager().registerOneOffTask(
    "debugSyncTask",
    backgroundSyncTask,
    existingWorkPolicy: ExistingWorkPolicy.replace,
  );

  final db = DatabaseProvider().database;
  final repository = ChatRepositoryImpl(db);

  final syncService = SyncService(repository);
  syncService.start();

  final notificationService = NotificationService();
  await notificationService.initialize();

  runApp(MyApp(repository: repository));
}

class MyApp extends StatelessWidget {
  final ChatRepositoryImpl repository;

  const MyApp({
    super.key,
    required this.repository,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: ChatPage(repository: repository),
    );
  }
}