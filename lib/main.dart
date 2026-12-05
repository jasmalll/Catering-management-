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
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        navigatorKey: appNavigatorKey,
        home: const MainNavigationScreen(),
      ),
    );
  }

  ThemeData _theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    const forest = Color(0xFF075E43);
    const mint = Color(0xFFB8F2CF);
    final background = dark ? const Color(0xFF0C1512) : const Color(0xFFF4F7F3);
    final surface = dark ? const Color(0xFF17231E) : Colors.white;
    final foreground = dark ? const Color(0xFFF1F7F2) : const Color(0xFF17251E);
    final border = dark ? const Color(0xFF2B3B33) : const Color(0xFFE3EAE4);
    final scheme = ColorScheme.fromSeed(seedColor: forest, brightness: brightness, surface: surface).copyWith(
      primary: dark ? mint : forest,
      secondary: const Color(0xFFE8AE58),
      surface: surface,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      cardColor: surface,
      dividerColor: border,
      splashFactory: InkSparkle.splashFactory,
      fontFamily: 'Roboto',
      visualDensity: VisualDensity.standard,
      textTheme: ThemeData(brightness: brightness).textTheme.apply(bodyColor: foreground, displayColor: foreground),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: foreground,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(color: foreground, fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: -.65),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: dark ? 0 : 1,
        shadowColor: Colors.black.withOpacity(dark ? 0 : .045),
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: BorderSide(color: border)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xFF1D2B24) : const Color(0xFFF7F9F6),
        hintStyle: TextStyle(color: dark ? const Color(0xFF9BAAA1) : const Color(0xFF89968D), fontSize: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: scheme.primary, width: 1.6)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(backgroundColor: scheme.primary, foregroundColor: dark ? const Color(0xFF102219) : Colors.white, elevation: 4),
      elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: dark ? const Color(0xFF102219) : Colors.white,
        minimumSize: const Size(0, 50),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      )),
      snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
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
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final entries = <({IconData icon, String label, int page})>[
      (icon: Icons.space_dashboard_rounded, label: 'Dashboard', page: 0),
      (icon: Icons.event_note_rounded, label: 'Work', page: 1),
      (icon: Icons.receipt_long_rounded, label: 'Expenses', page: 2),
      (icon: Icons.insights_rounded, label: 'Reports', page: 3),
    ];
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: SafeArea(top: false, child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 10), padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 7),
        decoration: BoxDecoration(color: theme.cardColor, borderRadius: BorderRadius.circular(25), border: Border.all(color: theme.dividerColor), boxShadow: [BoxShadow(color: Colors.black.withOpacity(dark ? .2 : .07), blurRadius: 24, offset: const Offset(0, 7))]),
        child: Row(children: [
          for (var i = 0; i < 2; i++) Expanded(child: _navItem(theme, entries[i].icon, entries[i].label, entries[i].page)),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: Material(color: theme.colorScheme.primary, shape: const CircleBorder(), elevation: 3, child: InkWell(customBorder: const CircleBorder(), onTap: _openAdd, child: const SizedBox(width: 54, height: 54, child: Icon(Icons.add_rounded, color: Colors.white, size: 31))))),
          for (var i = 2; i < 4; i++) Expanded(child: _navItem(theme, entries[i].icon, entries[i].label, entries[i].page)),
        ]),
      )),
    );
  }

  Widget _navItem(ThemeData theme, IconData icon, String label, int page) {
    final selected = _currentIndex == page;
    final color = selected ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant;
    return InkWell(borderRadius: BorderRadius.circular(18), onTap: () => setState(() => _currentIndex = page), child: AnimatedContainer(duration: const Duration(milliseconds: 220), padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2), decoration: BoxDecoration(color: selected ? color.withOpacity(.09) : Colors.transparent, borderRadius: BorderRadius.circular(18)), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 22, color: color), const SizedBox(height: 4), Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9.5, fontWeight: selected ? FontWeight.w900 : FontWeight.w600, color: color))])));
  }
}
