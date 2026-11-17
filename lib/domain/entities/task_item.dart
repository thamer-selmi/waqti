enum TaskPriority { low, medium, high }

class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    required this.notes,
    required this.createdAt,
    required this.priority,
    this.dueAt,
    this.completedAt,
  });

  final String id;
  final String title;
  final String notes;
  final DateTime createdAt;
  final TaskPriority priority;
  final DateTime? dueAt;
  final DateTime? completedAt;

  bool get isDone => completedAt != null;

  TaskItem copyWith({
    String? title,
    String? notes,
    TaskPriority? priority,
    DateTime? dueAt,
    bool clearDueAt = false,
    DateTime? completedAt,
    bool clearCompletedAt = false,
  }) {
    return TaskItem(
      id: id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      createdAt: createdAt,
      priority: priority ?? this.priority,
      dueAt: clearDueAt ? null : dueAt ?? this.dueAt,
      completedAt: clearCompletedAt ? null : completedAt ?? this.completedAt,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'notes': notes,
    'createdAt': createdAt.toIso8601String(),
    'priority': priority.name,
    'dueAt': dueAt?.toIso8601String(),
    'completedAt': completedAt?.toIso8601String(),
  };

  factory TaskItem.fromJson(Map<String, Object?> json) => TaskItem(
    id: json['id']! as String,
    title: json['title']! as String,
    notes: json['notes'] as String? ?? '',
    createdAt: DateTime.parse(json['createdAt']! as String),
    priority: TaskPriority.values.firstWhere(
      (value) => value.name == json['priority'],
      orElse: () => TaskPriority.medium,
    ),
    dueAt: json['dueAt'] == null
        ? null
        : DateTime.parse(json['dueAt']! as String),
    completedAt: json['completedAt'] == null
        ? null
        : DateTime.parse(json['completedAt']! as String),
  );
}
