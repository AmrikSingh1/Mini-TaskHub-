class TaskWork {
  final String id;
  final String taskId;
  String title;
  bool isDone;

  TaskWork({
    required this.id,
    required this.taskId,
    required this.title,
    this.isDone = false,
  });

  factory TaskWork.fromJson(Map<String, dynamic> json) {
    return TaskWork(
      id: json['id'].toString(),
      taskId: json['task_id'].toString(),
      title: json['title'] as String,
      isDone: json['is_done'] as bool? ?? false,
    );
  }
}
