import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/activity/presentation/activity_page.dart';
import '../../features/pets/presentation/pets_page.dart';
import '../../features/tracking/bloc/tracking_bloc.dart';
import '../../features/tracking/presentation/tracking_page.dart';
import '../theme/app_theme.dart';

GoRouter createAppRouter() {
  return GoRouter(
    initialLocation: '/track',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => _TabScaffold(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/track',
                builder: (context, state) => const TrackingPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/pets',
                builder: (context, state) => const PetsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/activity',
                builder: (context, state) => const ActivityPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

class _TabScaffold extends StatelessWidget {
  const _TabScaffold({required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final alert = context.select((TrackingBloc b) => b.state.alertActive);
    final tracking = context.select((TrackingBloc b) => b.state.isTracking);
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: [
          NavigationDestination(
            icon: Badge(
              isLabelVisible: alert || tracking,
              backgroundColor: alert ? AppTheme.danger : AppTheme.safe,
              smallSize: 8,
              child: const Icon(Icons.map_outlined),
            ),
            selectedIcon: const Icon(Icons.map_rounded),
            label: 'Track',
          ),
          const NavigationDestination(
            icon: Icon(Icons.pets_outlined),
            selectedIcon: Icon(Icons.pets_rounded),
            label: 'Pets',
          ),
          const NavigationDestination(
            icon: Icon(Icons.timeline_outlined),
            selectedIcon: Icon(Icons.timeline_rounded),
            label: 'Activity',
          ),
        ],
      ),
    );
  }
}
