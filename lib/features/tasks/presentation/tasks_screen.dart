import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/task_service.dart';
import '../../../core/models/user_model.dart';

/// Valittu suodatin.
final selectedFilterProvider = StateProvider<int>((ref) => 0);

/// Tehtävien hallintanäkymä.
class TasksScreen extends ConsumerWidget {
  const TasksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final canUseTasks = authState.canUseTasks;
    final userRole = authState.user?.role;
    final selectedFilter = ref.watch(selectedFilterProvider);
    final taskService = TaskService();

    final filters = TaskStatus.values.map((e) => e.displayName).toList();
    filters.insert(0, 'Kaikki');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tehtävät'),
        actions: [
          if (!canUseTasks && userRole != UserRole.superAdmin)
            IconButton(
              icon: const Icon(Icons.lock),
              tooltip: 'Ei käyttöoikeutta',
              onPressed: () {},
            ),
        ],
      ),
      body: Column(
        children: [
          if (!canUseTasks && userRole != UserRole.superAdmin)
            Container(
              padding: const EdgeInsets.all(16),
              color: AppColors.warning.withValues(alpha: 0.1),
              child: Row(
                children: [
                  const Icon(Icons.warning, color: AppColors.warning),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Yritykselläsi ei ole käyttöoikeutta tehtävälistaan. Ota yhteyttä ylläpitäjään.',
                      style: TextStyle(color: AppColors.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
          if (userRole == UserRole.superAdmin)
            Container(
              padding: const EdgeInsets.all(16),
              color: AppColors.info.withValues(alpha: 0.1),
              child: Row(
                children: [
                  const Icon(Icons.info, color: AppColors.info),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Et näe muiden yritysten tehtäviä tietosuojasyistä.',
                      style: TextStyle(color: AppColors.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
          SizedBox(
            height: 48,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: filters.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(filters[index]),
                    selected: selectedFilter == index,
                    onSelected: (selected) => ref.read(selectedFilterProvider.notifier).state = index,
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: _buildTasksList(context, taskService, authState, selectedFilter),
          ),
        ],
      ),
      floatingActionButton: canUseTasks || userRole == UserRole.superAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _showCreateTaskDialog(context, taskService, authState),
              icon: const Icon(Icons.add),
              label: const Text('Uusi tehtävä'),
            )
          : null,
    );
  }

  Widget _buildTasksList(BuildContext context, TaskService taskService, AuthState authState, int selectedFilter) {
    final userRole = authState.user?.role;
    final companyId = authState.company?.id ?? '';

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
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Virhe: ${snapshot.error}'));
        }

        final allTasks = snapshot.data ?? [];
        
        // Suodata tehtävät
        final filteredTasks = _filterTasks(allTasks, selectedFilter);

        if (filteredTasks.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.task, size: 64, color: AppColors.textSecondary),
                const SizedBox(height: 16),
                Text('Ei tehtäviä', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: () => _showCreateTaskDialog(context, taskService, authState),
                  icon: const Icon(Icons.add),
                  label: const Text('Luo tehtävä'),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: filteredTasks.length,
          itemBuilder: (context, index) {
            final task = filteredTasks[index];
            return _buildTaskCard(context, task, taskService, authState);
          },
        );
      },
    );
  }

  List<Task> _filterTasks(List<Task> tasks, int filterIndex) {
    if (filterIndex == 0) return tasks;
    
    final selectedStatus = TaskStatus.values[filterIndex - 1];
    return tasks.where((task) => task.status == selectedStatus).toList();
  }

  Widget _buildTaskCard(BuildContext context, Task task, TaskService taskService, AuthState authState) {
    final priorityColor = _getPriorityColor(task.priority);
    final statusColor = _getStatusColor(task.status);

    return Card(
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            title: Row(
              children: [
                Expanded(child: Text(task.title)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: priorityColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    task.priority.displayName,
                    style: TextStyle(color: priorityColor, fontSize: 12),
                  ),
                ),
              ],
            ),
            subtitle: Text('Eräpäivä: ${_formatDate(task.dueDate)} • ${task.assignedTo}'),
            trailing: PopupMenuButton<String>(
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'edit', child: Text('Muokkaa')),
                PopupMenuItem(
                  value: 'status',
                  child: Text(task.status == TaskStatus.completed ? 'Avaa uudelleen' : 'Merkitse valmiiksi'),
                ),
                const PopupMenuItem(value: 'delete', child: Text('Poista')),
              ],
              onSelected: (value) async {
                switch (value) {
                  case 'edit':
                    _showEditTaskDialog(context, task, taskService, authState);
                    break;
                  case 'status':
                    final newStatus = task.status == TaskStatus.completed 
                        ? TaskStatus.open 
                        : TaskStatus.completed;
                    await taskService.updateTaskStatus(task.id, newStatus);
                    break;
                  case 'delete':
                    _showDeleteTaskConfirmation(context, task, taskService);
                    break;
                }
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 12),
            child: Row(
              children: [
                Icon(Icons.calendar_today, size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(_formatDate(task.dueDate), style: const TextStyle(color: AppColors.textSecondary)),
                const SizedBox(width: 16),
                Icon(Icons.person, size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(task.assignedTo, style: const TextStyle(color: AppColors.textSecondary)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(task.status.displayName, style: TextStyle(color: statusColor)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getPriorityColor(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.high: return AppColors.error;
      case TaskPriority.medium: return AppColors.warning;
      case TaskPriority.low: return AppColors.success;
    }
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

  void _showCreateTaskDialog(BuildContext context, TaskService taskService, AuthState authState) {
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    final assignedToController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    TaskPriority selectedPriority = TaskPriority.medium;
    DateTime? selectedDueDate;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Uusi tehtävä'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Otsikko'),
                validator: (value) => value!.isEmpty ? 'Syötä otsikko' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: descriptionController,
                decoration: const InputDecoration(labelText: 'Kuvaus'),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: assignedToController,
                decoration: const InputDecoration(labelText: 'Vastuuhenkilö'),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<TaskPriority>(
                value: selectedPriority,
                items: TaskPriority.values.map((priority) {
                  return DropdownMenuItem(value: priority, child: Text(priority.displayName));
                }).toList(),
                onChanged: (value) => selectedPriority = value!,
                decoration: const InputDecoration(labelText: 'Prioriteetti'),
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (date != null) {
                    selectedDueDate = date;
                  }
                },
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Eräpäivä'),
                  child: Text(selectedDueDate != null 
                      ? _formatDate(selectedDueDate!) 
                      : 'Valitse päivämäärä'),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => context.pop(), child: const Text('Peruuta')),
          FilledButton(
            onPressed: () async {
              if (formKey.currentState!.validate() && selectedDueDate != null) {
                final newTask = Task(
                  id: '',
                  title: titleController.text,
                  description: descriptionController.text,
                  companyId: authState.company?.id ?? '',
                  assignedTo: assignedToController.text,
                  createdBy: authState.user?.id ?? '',
                  priority: selectedPriority,
                  status: TaskStatus.open,
                  dueDate: selectedDueDate!,
                  createdAt: DateTime.now(),
                );
                await taskService.createTask(newTask);
                if (context.mounted) context.pop();
              }
            },
            child: const Text('Luo'),
          ),
        ],
      ),
    );
  }

  void _showEditTaskDialog(BuildContext context, Task task, TaskService taskService, AuthState authState) {
    final titleController = TextEditingController(text: task.title);
    final descriptionController = TextEditingController(text: task.description);
    final assignedToController = TextEditingController(text: task.assignedTo);
    final formKey = GlobalKey<FormState>();
    TaskPriority selectedPriority = task.priority;
    DateTime selectedDueDate = task.dueDate;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Muokkaa tehtävää'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Otsikko'),
                validator: (value) => value!.isEmpty ? 'Syötä otsikko' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: descriptionController,
                decoration: const InputDecoration(labelText: 'Kuvaus'),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: assignedToController,
                decoration: const InputDecoration(labelText: 'Vastuuhenkilö'),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<TaskPriority>(
                value: selectedPriority,
                items: TaskPriority.values.map((priority) {
                  return DropdownMenuItem(value: priority, child: Text(priority.displayName));
                }).toList(),
                onChanged: (value) => selectedPriority = value!,
                decoration: const InputDecoration(labelText: 'Prioriteetti'),
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (date != null) {
                    selectedDueDate = date;
                  }
                },
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Eräpäivä'),
                  child: Text(_formatDate(selectedDueDate)),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => context.pop(), child: const Text('Peruuta')),
          FilledButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                await taskService.updateTask(task.id, {
                  'title': titleController.text,
                  'description': descriptionController.text,
                  'assignedTo': assignedToController.text,
                  'priority': selectedPriority.name,
                  'dueDate': selectedDueDate.toIso8601String(),
                });
                if (context.mounted) context.pop();
              }
            },
            child: const Text('Tallenna'),
          ),
        ],
      ),
    );
  }

  void _showDeleteTaskConfirmation(BuildContext context, Task task, TaskService taskService) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Poista tehtävä'),
        content: Text('Haluatko varmasti poistaa tehtävän "${task.title}"?'),
        actions: [
          TextButton(onPressed: () => context.pop(), child: const Text('Peruuta')),
          FilledButton(
            style: FilledButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: () async {
              await taskService.deleteTask(task.id);
              if (context.mounted) context.pop();
            },
            child: const Text('Poista'),
          ),
        ],
      ),
    );
  }
}
