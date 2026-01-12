import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'models/task_model.dart';
import 'services/storage.dart';
import 'services/settings_service.dart';
import 'pages/root_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await TaskStorage.create();
  await SettingsService.create();
  runApp(TaskFlowApp(storage: storage));
}

class TaskFlowApp extends StatelessWidget {
  final TaskStorageInterface storage;
  const TaskFlowApp({required this.storage, super.key});

  @override
  Widget build(BuildContext context) {
    final cs = ColorScheme.fromSeed(seedColor: Colors.indigo);
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => TaskModel(storage)),
      ],
      child: MaterialApp(
        title: 'TaskFlow',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: cs,
          useMaterial3: true,
          textTheme: GoogleFonts.interTextTheme(),
          visualDensity: VisualDensity.adaptivePlatformDensity,
          appBarTheme: AppBarTheme(
            backgroundColor: cs.primary,
            foregroundColor: cs.onPrimary,
            elevation: 2,
            centerTitle: false,
            toolbarHeight: 64,
            titleTextStyle: GoogleFonts.inter(
                fontSize: 20, fontWeight: FontWeight.w700, color: cs.onPrimary),
          ),
          // cardTheme: customized per-widget where needed
          floatingActionButtonTheme: FloatingActionButtonThemeData(
            backgroundColor: cs.secondary,
            foregroundColor: cs.onSecondary,
            elevation: 4,
          ),
        ),
        home: RootPage(),
      ),
    );
  }
}
