import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'core/theme/app_colors.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/dashboard/presentation/dashboard_screen.dart';
import 'features/company/presentation/companies_screen.dart';
import 'features/employees/presentation/employees_screen.dart';
import 'features/forms/presentation/forms_screen.dart';
import 'features/tasks/presentation/tasks_screen.dart';
import 'features/settings/presentation/settings_screen.dart';

/// Pääsovelluswidget BC Smart Things -sovellukselle.
class BCSmartThingsApp extends StatelessWidget {
  const BCSmartThingsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'BC Smart Things',
      theme: _buildTheme(context),
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
    );
  }

  /// Rakentaa sovelluksen teeman.
  ThemeData _buildTheme(BuildContext context) {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        surface: AppColors.surface,
        error: AppColors.error,
      ),
      scaffoldBackgroundColor: AppColors.surface,
    );
  }

  static final _router = GoRouter(
    initialLocation: '/login',
    routes: [
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) {
          final currentRoute = state.uri.path;
          if (currentRoute == '/login') return child;
          return MainLayout(child: child);
        },
        routes: [
          GoRoute(
            path: '/',
            name: 'dashboard',
            builder: (context, state) => const DashboardScreen(),
          ),
          GoRoute(
            path: '/companies',
            name: 'companies',
            builder: (context, state) => const CompaniesScreen(),
          ),
          GoRoute(
            path: '/employees',
            name: 'employees',
            builder: (context, state) => const EmployeesScreen(),
          ),
          GoRoute(
            path: '/forms',
            name: 'forms',
            builder: (context, state) => const FormsScreen(),
          ),
          GoRoute(
            path: '/tasks',
            name: 'tasks',
            builder: (context, state) => const TasksScreen(),
          ),
          GoRoute(
            path: '/settings',
            name: 'settings',
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),
    ],
    errorPageBuilder: (context, state) => MaterialPage(
      child: Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: AppColors.error),
              const SizedBox(height: 16),
              Text('Sivua ei löydy', style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text('Reitti: ${state.uri}', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: 24),
              FilledButton.icon(onPressed: () => context.go('/'), icon: const Icon(Icons.home), label: const Text('Palaa etusivulle')),
            ],
          ),
        ),
      ),
    ),
  );
}

  /// Pääasetteluwidget, joka sisältää navigaation ja sisällön.
class MainLayout extends StatelessWidget {
  final Widget child;
  const MainLayout({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final currentRoute = GoRouterState.of(context).uri.path;
    final navItems = [
      const _NavItem(path: '/', label: 'Koti', icon: Icons.dashboard),
      const _NavItem(path: '/companies', label: 'Yritykset', icon: Icons.business),
      const _NavItem(path: '/employees', label: 'Henkilöstö', icon: Icons.people),
      const _NavItem(path: '/forms', label: 'Lomakkeet', icon: Icons.description),
      const _NavItem(path: '/tasks', label: 'Työt', icon: Icons.task_alt),
    ];

    return Scaffold(
      body: Row(
        children: [
          if (MediaQuery.of(context).size.width >= 840)
            NavigationRail(
              selectedIndex: navItems.indexWhere((item) => currentRoute.startsWith(item.path)),
              destinations: navItems.map((item) => NavigationRailDestination(icon: Icon(item.icon), label: Text(item.label))).toList(),
              labelType: NavigationRailLabelType.all,
              onDestinationSelected: (index) => context.go(navItems[index].path),
            )
          else
            const SizedBox.shrink(),
          Expanded(child: child),
        ],
      ),
      bottomNavigationBar: MediaQuery.of(context).size.width < 840
          ? NavigationBar(
              selectedIndex: navItems.indexWhere((item) => currentRoute.startsWith(item.path)),
              destinations: navItems.map((item) => NavigationDestination(icon: Icon(item.icon), label: item.label)).toList(),
              onDestinationSelected: (index) => context.go(navItems[index].path),
            )
          : null,
    );
  }
}

class _NavItem {
  final String path;
  final String label;
  final IconData icon;
  const _NavItem({required this.path, required this.label, required this.icon});
}
