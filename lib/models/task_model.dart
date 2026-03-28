import 'package:mini_taskhub/models/profile_model.dart';
import 'package:mini_taskhub/models/task_work_model.dart';

class Task {
  final String id;
  final String userId;
  final String title;
  final String? description;
  final String status; // 'pending' or 'completed'
  final DateTime? dueDate;
  final String? timeOfDay;
  final DateTime createdAt;
  final List<Profile> members;
  final List<TaskWork> works;

  Task({
    required this.id,
    required this.userId,
    required this.title,
    this.description,
    this.status = 'pending',
    this.dueDate,
    this.timeOfDay,
    required this.createdAt,
    this.members = const [],
    this.works = const [],
  });

  factory Task.fromJson(Map<String, dynamic> json) {
    // Parse members
    final membersList = <Profile>[];
    if (json['task_members'] != null) {
      for (var item in json['task_members']) {
        if (item['profiles'] != null) {
          membersList.add(Profile.fromJson(item['profiles']));
        }
      }
    }

    // Parse works
    final worksList = <TaskWork>[];
    if (json['task_works'] != null) {
      for (var item in json['task_works']) {
        worksList.add(TaskWork.fromJson(item));
      }
    }

    return Task(
      id: json['id'] != null ? json['id'].toString() : '',
      userId: json['user_id'] != null ? json['user_id'].toString() : '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      status: json['status']?.toString() ?? 'pending',
      timeOfDay: json['time_of_day']?.toString(),
      dueDate: json['due_date'] != null
          ? DateTime.tryParse(json['due_date'].toString())
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      members: membersList,
      works: worksList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'title': title,
      'description': description,
      'status': status,
      'due_date': dueDate?.toIso8601String(),
      'time_of_day': timeOfDay,
    };
  }

  Task copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    String? status,
    DateTime? dueDate,
    String? timeOfDay,
    DateTime? createdAt,
    List<Profile>? members,
    List<TaskWork>? works,
  }) {
    return Task(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      dueDate: dueDate ?? this.dueDate,
      timeOfDay: timeOfDay ?? this.timeOfDay,
      createdAt: createdAt ?? this.createdAt,
      members: members ?? this.members,
      works: works ?? this.works,
    );
  }

  bool get isCompleted => status == 'completed';

  int get completionPercentage {
    if (works.isEmpty) return isCompleted ? 100 : 0;
    int doneWorks = works.where((w) => w.isDone).length;
    return ((doneWorks / works.length) * 100).round();
  }
}
