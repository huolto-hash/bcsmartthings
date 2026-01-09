import 'supabase_service.dart';

/// Tehtävien tila.
enum TaskStatus {
  open('Avoin'),
  inProgress('Työn alla'),
  completed('Valmis');

  final String displayName;
  const TaskStatus(this.displayName);
}

/// Tehtävien prioriteetti.
enum TaskPriority {
  low('Matala', 1),
  medium('Keskitaso', 2),
  high('Korkea', 3);

  final String displayName;
  final int value;
  const TaskPriority(this.displayName, this.value);
}

/// Tehtävien malli.
class Task {
  final String id;
  final String title;
  final String description;
  final String companyId;
  final String assignedTo;
  final String createdBy;
  final TaskPriority priority;
  final TaskStatus status;
  final DateTime dueDate;
  final DateTime createdAt;
  final DateTime? completedAt;

  Task({
    required this.id,
    required this.title,
    required this.description,
    required this.companyId,
    required this.assignedTo,
    required this.createdBy,
    required this.priority,
    required this.status,
    required this.dueDate,
    required this.createdAt,
    this.completedAt,
  });

  factory Task.fromMap(Map<String, dynamic> map) {
    return Task(
      id: map['id'] as String,
      title: map['title'] as String,
      description: map['description'] as String,
      companyId: map['company_id'] as String,
      assignedTo: map['assigned_to'] as String,
      createdBy: map['created_by'] as String,
      priority: _parsePriority(map['priority']),
      status: _parseStatus(map['status'] as String),
      dueDate: DateTime.parse(map['due_date'] as String),
      createdAt: DateTime.parse(map['created_at'] as String),
      completedAt: map['completed_at'] != null
          ? DateTime.parse(map['completed_at'] as String)
          : null,
    );
  }

  static TaskPriority _parsePriority(dynamic value) {
    if (value is String) {
      return TaskPriority.values.firstWhere(
        (e) => e.name == value,
        orElse: () => TaskPriority.medium,
      );
    }
    return TaskPriority.medium;
  }

  static TaskStatus _parseStatus(dynamic value) {
    if (value is String) {
      return TaskStatus.values.firstWhere(
        (e) => e.name == value,
        orElse: () => TaskStatus.open,
      );
    }
    return TaskStatus.open;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'company_id': companyId,
      'assigned_to': assignedTo,
      'created_by': createdBy,
      'priority': priority.name,
      'status': status.name,
      'due_date': dueDate.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
    };
  }
}

/// Tehtävien Supabase-palvelu.
/// Toimii kaikilla alustoilla ilman C++ SDK -riippuvuuksia.
class TaskService {
  final SupabaseService _supabaseService;

  TaskService() : _supabaseService = SupabaseService.instance;

  /// Hae kaikki tehtävät.
  Future<List<Task>> getAllTasks() async {
    final documents = await _supabaseService.getTable('tasks');
    return documents.map((doc) => Task.fromMap(doc)).toList();
  }

  /// Hae tehtävät yrityksen mukaan.
  Future<List<Task>> getTasksByCompany(String companyId) async {
    final documents = await _supabaseService.getDocumentsWhere('tasks', 'company_id', companyId);
    return documents.map((doc) => Task.fromMap(doc)).toList();
  }

  /// Hae tehtävä ID:llä.
  Future<Task?> getTask(String taskId) async {
    final doc = await _supabaseService.getDocument('tasks', taskId);
    if (doc != null) {
      return Task.fromMap(doc);
    }
    return null;
  }

  /// Luo uusi tehtävä.
  Future<String> createTask(Task task) async {
    final id = task.id.isEmpty ? DateTime.now().millisecondsSinceEpoch.toString() : task.id;
    await _supabaseService.insertDocument('tasks', task.toMap()..['id'] = id);
    return id;
  }

  /// Päivitä tehtävä.
  Future<void> updateTask(String taskId, Map<String, dynamic> data) async {
    await _supabaseService.updateDocument('tasks', taskId, data);
  }

  /// Päivitä tehtävän status.
  Future<void> updateTaskStatus(String taskId, TaskStatus status) async {
    final updateData = {'status': status.name};
    if (status == TaskStatus.completed) {
      updateData['completed_at'] = DateTime.now().toIso8601String();
    }
    await updateTask(taskId, updateData);
  }

  /// Poista tehtävä.
  Future<void> deleteTask(String taskId) async {
    await _supabaseService.deleteDocument('tasks', taskId);
  }
}
