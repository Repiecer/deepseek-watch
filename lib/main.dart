import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'providers/config_provider.dart';
import 'providers/balance_provider.dart';
import 'providers/usage_provider.dart';
import 'screens/dashboard_screen.dart';
import 'screens/usage_detail_screen.dart';
import 'screens/settings_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterSecureStorage();

  final configProvider = ConfigProvider();
  await configProvider.loadConfig();

  final balanceProvider = BalanceProvider();
  if (configProvider.balanceJson != null) {
    balanceProvider.loadFromJson(configProvider.balanceJson!);
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: configProvider),
        ChangeNotifierProvider.value(value: balanceProvider),
        ChangeNotifierProvider(create: (_) => UsageProvider()),
      ],
      child: const DeepSeekMonitorApp(),
    ),
  );
}

class DeepSeekMonitorApp extends StatelessWidget {
  const DeepSeekMonitorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DeepSeek Watch',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0D1117),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF3A82F7),
          secondary: Color(0xFF3A82F7),
        ),
        useMaterial3: true,
      ),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen>
    with WidgetsBindingObserver {
  int _currentIndex = 0;
  Timer? _refreshTimer;

  final _screens = const [
    DashboardScreen(),
    UsageDetailScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setupAutoRefresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshAll();
    }
  }

  void _setupAutoRefresh() {
    _refreshTimer?.cancel();
    final config = context.read<ConfigProvider>();
    if (!config.autoRefreshEnabled || !config.isConfigured || config.token == null) return;
    _refreshTimer = Timer.periodic(
      Duration(seconds: config.refreshIntervalSeconds),
      (_) => _refreshAll(),
    );
  }

  void _refreshAll() {
    final config = context.read<ConfigProvider>();
    if (!config.isConfigured || config.token == null) return;
    final token = config.token!;
    context.read<UsageProvider>().fetchUsage(token);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: Color(0xFF30363D), width: 0.5),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (i) => setState(() => _currentIndex = i),
          backgroundColor: const Color(0xFF161B22),
          selectedItemColor: const Color(0xFF3A82F7),
          unselectedItemColor: Colors.grey[600],
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(
                icon: Icon(Icons.dashboard_outlined),
                activeIcon: Icon(Icons.dashboard),
                label: '概览'),
            BottomNavigationBarItem(
                icon: Icon(Icons.bar_chart_outlined),
                activeIcon: Icon(Icons.bar_chart),
                label: '用量'),
            BottomNavigationBarItem(
                icon: Icon(Icons.settings_outlined),
                activeIcon: Icon(Icons.settings),
                label: '设置'),
          ],
        ),
      ),
    );
  }
}
