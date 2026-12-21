import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'data/app_repository.dart';
import 'screens/app_screens.dart';
import 'screens/feature_screens.dart';

class BloodConnectApp extends StatefulWidget {
  const BloodConnectApp({super.key, required this.repository});

  final AppRepository repository;

  @override
  State<BloodConnectApp> createState() => _BloodConnectAppState();
}

class _BloodConnectAppState extends State<BloodConnectApp> {
  AuthSession? _session;
  bool _checkingSession = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final session = await widget.repository.restoreSession();
    if (!mounted) return;
    setState(() {
      _session = session;
      _checkingSession = false;
    });
  }

  void _startSession(AuthSession session) {
    setState(() => _session = session);
  }

  Future<void> _signOut() async {
    await widget.repository.signOut();
    if (mounted) setState(() => _session = null);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BloodConnect ZM',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: _checkingSession
          ? const _SplashScreen()
          : _session == null
              ? WelcomeScreen(
                  repository: widget.repository,
                  onAuthenticated: _startSession,
                )
              : AppShell(
                  repository: widget.repository,
                  session: _session!,
                  onSignOut: _signOut,
                ),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _BloodDropMark(size: 64),
            SizedBox(height: 18),
            Text(
              'BloodConnect ZM',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.repository,
    required this.session,
    required this.onSignOut,
  });

  final AppRepository repository;
  final AuthSession session;
  final Future<void> Function() onSignOut;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  List<_NavItem> get _items => switch (widget.session.role) {
        UserRole.donor => const [
            _NavItem('Home', Icons.home_rounded),
            _NavItem('Opportunities', Icons.bloodtype_rounded),
            _NavItem('Activity', Icons.notifications_none_rounded),
            _NavItem('Profile', Icons.person_outline_rounded),
          ],
        UserRole.requester => const [
            _NavItem('Home', Icons.home_rounded),
            _NavItem('My requests', Icons.assignment_outlined),
            _NavItem('Find donors', Icons.people_alt_outlined),
            _NavItem('Profile', Icons.person_outline_rounded),
          ],
        UserRole.facility => const [
            _NavItem('Overview', Icons.space_dashboard_outlined),
            _NavItem('Requests', Icons.fact_check_outlined),
            _NavItem('Profile', Icons.person_outline_rounded),
          ],
        UserRole.admin => const [
            _NavItem('Overview', Icons.space_dashboard_outlined),
            _NavItem('Requests', Icons.fact_check_outlined),
            _NavItem('Donors', Icons.people_alt_outlined),
            _NavItem('Facilities', Icons.local_hospital_outlined),
            _NavItem('Profile', Icons.person_outline_rounded),
          ],
      };

  Widget _page() {
    final repository = widget.repository;
    final session = widget.session;
    if (_selectedIndex == 0) {
      return DashboardScreen(
        repository: repository,
        session: session,
        onSelectTab: (index) => setState(() => _selectedIndex = index),
      );
    }
    if (session.role == UserRole.donor && _selectedIndex == 1) {
      return DiscoveryScreen(repository: repository, session: session);
    }
    if (session.role == UserRole.requester && _selectedIndex == 1) {
      return RequestListScreen(repository: repository, session: session);
    }
    if (session.role == UserRole.requester && _selectedIndex == 2) {
      return DiscoveryScreen(repository: repository, session: session);
    }
    if (session.role == UserRole.admin && _selectedIndex == 1) {
      return AdminRequestsScreen(repository: repository, session: session);
    }
    if (session.role == UserRole.admin && _selectedIndex == 2) {
      return DonorDirectoryScreen(
          repository: repository, isPreview: session.isPreview);
    }
    if (session.role == UserRole.admin && _selectedIndex == 3) {
      return AdminFacilitiesScreen(
          repository: repository, isPreview: session.isPreview);
    }
    if (session.role == UserRole.facility && _selectedIndex == 1) {
      return AdminRequestsScreen(repository: repository, session: session);
    }
    if (session.role == UserRole.donor && _selectedIndex == 2) {
      return ActivityScreen(repository: repository, session: session);
    }
    return ProfileScreen(session: session, onSignOut: widget.onSignOut);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: _page()),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: [
          for (final item in _items)
            NavigationDestination(icon: Icon(item.icon), label: item.label),
        ],
      ),
    );
  }
}

class _NavItem {
  const _NavItem(this.label, this.icon);
  final String label;
  final IconData icon;
}

class _BloodDropMark extends StatelessWidget {
  const _BloodDropMark({this.size = 34});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.red,
        borderRadius: BorderRadius.circular(size * .35),
      ),
      child:
          Icon(Icons.water_drop_rounded, color: Colors.white, size: size * .58),
    );
  }
}
