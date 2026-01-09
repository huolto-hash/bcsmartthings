import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/task_service.dart';
import '../../../core/services/form_service.dart';
import '../../../core/models/user_model.dart';

/// Kojelautanäkymä, joka näyttää käyttäjän tiedot ja pikatoiminnot.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final company = authState.company;
    final taskService = TaskService();
    final formService = FormService();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Kojelauta'),
            if (user != null)
              Text(
                user.role == UserRole.superAdmin 
                  ? 'Tuusulan Kylmähuolto Oy' 
                  : company?.name ?? '',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
          ],
        ),
        actions: [
          if (user != null)
            Chip(
              label: Text(user.role.displayName),
              backgroundColor: user.role == UserRole.superAdmin 
                ? AppColors.error.withValues(alpha: 0.2)
                : AppColors.primary.withValues(alpha: 0.2),
              labelStyle: TextStyle(
                color: user.role == UserRole.superAdmin 
                  ? AppColors.error 
                  : AppColors.primary,
              ),
            ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              ref.read(authProvider.notifier).logout();
              context.go('/login');
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tervetuloa, ${user?.firstName}!', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(_getRoleDescription(user?.role), style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 24),

            if (user?.role != UserRole.superAdmin && company != null)
              _buildCompanyFeatures(context, company.enabledFeatures),
            
            const SizedBox(height: 24),

            _buildQuickActions(context, user?.role),
            const SizedBox(height: 24),

            _buildRecentTasks(context, taskService, company?.id ?? '', user?.role),
            const SizedBox(height: 24),

            _buildRecentForms(context, formService),
          ],
        ),
      ),
    );
  }

  String _getRoleDescription(UserRole? role) {
    if (role == null) return '';
    switch (role) {
      case UserRole.superAdmin:
        return 'Sovelluksen ylläpitäjä - Voit hallita yrityksiä ja käyttöoikeuksia';
      case UserRole.companyAdmin:
        return 'Yrityksen ylläpitäjä - Voit hallita yrityksesi työntekijöitä ja tietoja';
      case UserRole.employee:
        return 'Työntekijä - Voit käyttää lomakkeita ja tehtävälistaa yrityksesi oikeuksien mukaan';
    }
  }

  Widget _buildCompanyFeatures(BuildContext context, Set<CompanyFeature> features) {
    if (features.isEmpty) return const SizedBox.shrink();

    return Card(
      color: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.settings, color: AppColors.primary),
                const SizedBox(width: 8),
                Text('Yrityksen ominaisuudet', style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: features.map((feature) {
                return Chip(
                  label: Text(feature.displayName),
                  backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                  labelStyle: const TextStyle(color: AppColors.primary),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context, UserRole? role) {
    final actions = <Map<String, dynamic>>[];

    if (role == UserRole.superAdmin) {
      actions.addAll([
        {'icon': Icons.business, 'label': 'Yritykset', 'route': '/companies', 'subtitle': 'Hallitse yrityksiä'},
        {'icon': Icons.people, 'label': 'Käyttäjät', 'route': '/users', 'subtitle': 'Hallitse käyttäjiä'},
      ]);
    }

    if (role == UserRole.companyAdmin) {
      actions.addAll([
        {'icon': Icons.business, 'label': 'Yritys', 'route': '/company/edit', 'subtitle': 'Muokkaa tietoja'},
        {'icon': Icons.people, 'label': 'Työntekijät', 'route': '/employees', 'subtitle': 'Hallitse henkilöstöä'},
      ]);
    }

    actions.add({'icon': Icons.description, 'label': 'Lomakkeet', 'route': '/forms', 'subtitle': 'Täytä lomakkeita'});
    actions.add({'icon': Icons.task_alt, 'label': 'Tehtävät', 'route': '/tasks', 'subtitle': 'Hallitse töitä'});

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Pikatoiminnot', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: actions.map((action) {
            return ActionChip(
              avatar: Icon(action['icon'] as IconData, color: AppColors.primary),
              label: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(action['label'] as String),
                  Text(action['subtitle'] as String, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                ],
              ),
              onPressed: () => context.go(action['route'] as String),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildRecentTasks(BuildContext context, TaskService taskService, String companyId, UserRole? userRole) {
    late final Future<List<Task>> futureTasks;
    
    if (userRole == UserRole.superAdmin) {
      futureTasks = taskService.getAllTasks();
    } else {
      futureTasks = taskService.getTasksByCompany(companyId);
    }

    return FutureBuilder<List<Task>>(
      future: futureTasks,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }

        if (snapshot.hasError) {
          return const SizedBox.shrink();
        }

        final tasks = snapshot.data ?? [];
        final recentTasks = tasks.take(3).toList();

        if (recentTasks.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Viimeisimmät tehtävät', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            ...recentTasks.map((task) {
              final statusColor = _getStatusColor(task.status);
              return Card(
                color: AppColors.surface,
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Icon(task.status == TaskStatus.completed ? Icons.check_circle : Icons.task_alt, color: statusColor),
                  title: Text(task.title),
                  subtitle: Text('${task.status.displayName} • ${task.assignedTo}'),
                  trailing: Text(_formatDate(task.dueDate), style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Widget _buildRecentForms(BuildContext context, FormService formService) {
    return FutureBuilder<List<FormTemplate>>(
      future: formService.getAllTemplates(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }

        if (snapshot.hasError) {
          return const SizedBox.shrink();
        }

        final templates = snapshot.data ?? [];
        final recentTemplates = templates.take(3).toList();

        if (recentTemplates.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Lomakemallit', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            ...recentTemplates.map((template) {
              return Card(
                color: AppColors.surface,
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.description, color: AppColors.primary),
                  title: Text(template.title),
                  subtitle: Text(template.type),
                  onTap: () => context.go('/forms'),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Color _getStatusColor(TaskStatus status) {
    switch (status) {
      case TaskStatus.completed: return AppColors.success;
      case TaskStatus.inProgress: return AppColors.info;
      case TaskStatus.open: return AppColors.warning;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}.${date.month}.${date.year}';
  }
}
