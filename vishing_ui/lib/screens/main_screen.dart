import 'package:flutter/material.dart';
import '../screens/call_stream_page.dart';
import '../screens/dashboard_page.dart';
import '../screens/settings_page.dart';
import '../screens/pin_screen.dart';
import '../services/security_service.dart';
import '../l10n/app_localizations.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;
  bool _wasInBackground = false;

  final List<Widget> _pages = const [
    DashboardPage(),
    CallStreamPage(),
    SettingsPage(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // [S1] Uygulama arka plana alınıp geri açılınca PIN kontrolü
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _wasInBackground = true;
    } else if (state == AppLifecycleState.resumed && _wasInBackground) {
      _wasInBackground = false;
      _checkPinOnResume();
    }
  }

  Future<void> _checkPinOnResume() async {
    final hasPin = await SecurityService.hasPin();
    if (hasPin && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PinScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        backgroundColor: theme.colorScheme.surface,
        indicatorColor: theme.colorScheme.primary.withValues(alpha: 0.2),
        elevation: 0,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.dashboard_rounded),
            label: l10n.navDashboard,
          ),
          NavigationDestination(
            icon: const Icon(Icons.radar_rounded),
            label: l10n.navLiveScan,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_rounded),
            label: l10n.navSettings,
          ),
        ],
      ),
    );
  }
}
