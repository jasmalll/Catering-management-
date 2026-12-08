import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'providers/catering_provider.dart';
import 'services/notification_service.dart';
import 'screens/home_dashboard_page.dart';
import 'screens/works_page.dart';
import 'screens/expenses_page.dart';
import 'screens/summary_page.dart';
import 'theme/caterpro_theme_controller.dart';
import 'theme/cp_theme.dart';
import 'widgets/cp_nav_bar.dart';
import 'app_navigation.dart';
import 'screens/add_entry_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox('works_box');
  await Hive.openBox('expenses_box');
  await Hive.openBox('settings_box');
  try {
    await NotificationService.init();
  } catch (error) {
    debugPrint('Notification init error: $error');
  }
  NotificationService.onWorkTap = openWorkDetailsById;
  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => CateringProvider()..loadDataFromStorage()),
      ChangeNotifierProvider(create: (_) => CaterProThemeController()..load()),
    ],
    child: const CaterProApp(),
  ));
}

class CaterProApp extends StatelessWidget {
  const CaterProApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<CaterProThemeController>(
      builder: (context, controller, _) => MaterialApp(
        title: 'CaterPro',
        debugShowCheckedModeBanner: false,
        themeMode: controller.themeMode,
        theme: buildCaterProTheme(Brightness.light),
        darkTheme: buildCaterProTheme(Brightness.dark),
        navigatorKey: appNavigatorKey,
        home: const MainNavigationScreen(),
      ),
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});
  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  final List<Widget> _pages = const [HomeDashboardPage(), WorksPage(), ExpensesPage(), SummaryPage()];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final id = pendingNotificationWorkId;
      if (id != null) { pendingNotificationWorkId = null; openWorkDetailsById(id); }
    });
  }

  void _openAdd() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AddEntryPage()));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: CpNavBar(
        index: _currentIndex,
        onSelect: (i) => setState(() => _currentIndex = i),
        onAdd: _openAdd,
        items: const [
          CpNavItem(Icons.space_dashboard_outlined, Icons.space_dashboard_rounded, 'Dashboard'),
          CpNavItem(Icons.event_note_outlined, Icons.event_note_rounded, 'Works'),
          CpNavItem(Icons.receipt_long_outlined, Icons.receipt_long_rounded, 'Expenses'),
          CpNavItem(Icons.insights_outlined, Icons.insights_rounded, 'Reports'),
        ],
      ),
    );
  }
}
