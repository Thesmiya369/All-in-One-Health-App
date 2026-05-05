import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_controller.dart';
import '../../services/emergency_contacts_service.dart';
import '../../services/health_alerts_service.dart';
import '../constants/app_colors.dart';

class NavigationItem {
  final String label;
  final IconData icon;
  final String route;

  const NavigationItem({
    required this.label,
    required this.icon,
    required this.route,
  });
}

const List<NavigationItem> appNavigation = [
  NavigationItem(label: 'Home', icon: Icons.dashboard_outlined, route: '/dashboard'),
  NavigationItem(label: 'Profile', icon: Icons.person_outline, route: '/profile'),
  NavigationItem(label: 'Health Records and Reports', icon: Icons.description_outlined, route: '/health-records'),
  NavigationItem(label: 'Medical Report Scanner', icon: Icons.biotech_outlined, route: '/lab-report-scanner'),
  NavigationItem(label: 'AI Analysis', icon: Icons.psychology_outlined, route: '/ai-analysis'),
  NavigationItem(label: 'Medication', icon: Icons.medication_outlined, route: '/medication'),
  NavigationItem(label: 'Lifestyle', icon: Icons.favorite_border, route: '/lifestyle'),
  NavigationItem(label: 'Emergency', icon: Icons.warning_amber_outlined, route: '/emergency'),
  NavigationItem(label: 'Insurance', icon: Icons.shield_outlined, route: '/insurance'),
  NavigationItem(label: 'Admin', icon: Icons.admin_panel_settings_outlined, route: '/admin'),
  NavigationItem(label: 'Devices', icon: Icons.watch, route: '/devices'),
];

const List<NavigationItem> adminNavigation = [
  NavigationItem(label: 'Overview', icon: Icons.admin_panel_settings_outlined, route: '/admin'),
  NavigationItem(label: 'Users', icon: Icons.people_alt_outlined, route: '/admin/users'),
  NavigationItem(label: 'Reports', icon: Icons.fact_check_outlined, route: '/admin/reports'),
  NavigationItem(label: 'Devices', icon: Icons.settings_input_component_outlined, route: '/admin/devices'),
];

const String _homeRoute = '/dashboard';

class AppShell extends ConsumerStatefulWidget {
  final Widget child;

  const AppShell({super.key, required this.child});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  Timer? _sosPressTimer;

  int _selectedIndex(String location, List<NavigationItem> items) {
    var bestIndex = 0;
    var bestMatchLength = -1;

    for (var i = 0; i < items.length; i++) {
      final route = items[i].route;
      if (location.startsWith(route) && route.length > bestMatchLength) {
        bestIndex = i;
        bestMatchLength = route.length;
      }
    }

    return bestMatchLength == -1 ? 0 : bestIndex;
  }

  @override
  void dispose() {
    _sosPressTimer?.cancel();
    super.dispose();
  }

  void _startSosPress(BuildContext context) {
    _sosPressTimer?.cancel();
    _sosPressTimer = Timer(const Duration(milliseconds: 260), () async {
      final state = ref.read(emergencyContactsProvider);
      final defaultContact = state.defaultContact;
      final result = await ref.read(emergencyContactsProvider.notifier).triggerDefaultEmergency();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.callPlaced
                ? 'Emergency call placed to ${defaultContact?.name ?? 'default contact'}${result.smsSent ? ' and SMS sent' : ''}.'
                : (result.reason ?? 'Unable to place emergency call.'),
          ),
        ),
      );
    });
  }

  void _endSosPress() {
    _sosPressTimer?.cancel();
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    final authState = ref.watch(authControllerProvider);
    final alerts = ref.watch(healthAlertsControllerProvider);
    final isAdmin = authState.user?.isAdmin ?? false;
    final isAdminArea = isAdmin && location.startsWith('/admin');
    final unreadCount = alerts.where((e) => !e.isRead).length;
    final navItems = isAdminArea
        ? adminNavigation
        : (isAdmin ? appNavigation : appNavigation.where((item) => item.route != '/admin').toList());
    final isHomeRoute = location == _homeRoute;
    final navigator = Navigator.of(context);
    final hasNavigationHistory = navigator.canPop();
    final isTopLevelDestination = navItems.any((item) => item.route == location);

    return PopScope(
      canPop: hasNavigationHistory || isHomeRoute,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || !context.mounted) {
          return;
        }

        if (!isHomeRoute && !hasNavigationHistory && isTopLevelDestination) {
          context.go(_homeRoute);
        }
      },
      child: Scaffold(
      drawer: Drawer(
        backgroundColor: Colors.white,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.sage500,
                      child: Icon(Icons.favorite, color: Colors.white, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      isAdminArea ? 'Admin Console' : 'Health App',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                  children: [
                    for (final item in navItems)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: ListTile(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          selected: item.route == navItems[_selectedIndex(location, navItems)].route,
                          selectedColor: Colors.white,
                          selectedTileColor: AppColors.sage500,
                          iconColor: AppColors.sage600,
                          textColor: AppColors.sage700,
                          leading: Icon(item.icon),
                          title: Text(item.label),
                          onTap: () {
                            Navigator.of(context).maybePop();
                            if (location != item.route) {
                              context.go(item.route);
                            }
                          },
                        ),
                      ),
                    const Divider(color: AppColors.sage200),
                    ListTile(
                      leading: const Icon(Icons.logout, color: AppColors.sage700),
                      title: const Text('Logout'),
                      onTap: () async {
                        Navigator.of(context).maybePop();
                        await ref.read(authControllerProvider.notifier).logout();
                        if (context.mounted) context.go('/login');
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isAdminArea ? 'Admin Workspace' : 'All-in-One Health',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(
              isAdminArea
                  ? 'Admin access${authState.user != null ? ' | ${authState.user!.email}' : ''}'
                  : 'Good to see you${authState.user != null ? ', ${authState.user!.name.split(' ').first}' : ''}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage600),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {
              if (location != '/notifications') {
                context.push('/notifications');
              }
            },
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.notifications_none),
                if (unreadCount > 0)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: const BoxDecoration(
                        color: AppColors.danger,
                        borderRadius: BorderRadius.all(Radius.circular(10)),
                      ),
                      child: Text(
                        unreadCount > 99 ? '99+' : unreadCount.toString(),
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (location.startsWith('/dashboard'))
            GestureDetector(
              onTapDown: (_) => _startSosPress(context),
              onTapUp: (_) => _endSosPress(),
              onTapCancel: _endSosPress,
              child: IconButton(
                tooltip: 'Press and hold briefly for emergency call',
                icon: const Icon(Icons.sos, color: AppColors.danger),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Press and hold the SOS icon briefly to trigger emergency call.')),
                  );
                },
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: PopupMenuButton<String>(
              tooltip: 'Account menu',
              offset: const Offset(0, 42),
              onSelected: (value) async {
                if (value == 'account') {
                  if (location != '/profile') {
                    context.go('/profile');
                  }
                  return;
                }

                if (value == 'logout') {
                  await ref.read(authControllerProvider.notifier).logout();
                  if (context.mounted) context.go('/login');
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem<String>(
                  value: 'account',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.person_outline),
                    title: Text('Account'),
                  ),
                ),
                PopupMenuItem<String>(
                  value: 'logout',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.logout),
                    title: Text('Logout'),
                  ),
                ),
              ],
              child: CircleAvatar(
                backgroundColor: AppColors.sage200,
                child: Text(
                  authState.user?.initials ?? 'U',
                  style: const TextStyle(color: AppColors.sage800, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFF2FBF6),
              Color(0xFFE8F5EF),
              Color(0xFFF8FBFA),
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: widget.child,
          ),
        ),
      ),
      ),
    );
  }
}
