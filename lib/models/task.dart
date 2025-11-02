class TaskModel {
  final int? id;
  String title;
  String? description;
  bool completed;
  String? username;

  TaskModel({
    this.id,
    required this.title,
    this.description,
    this.completed = false,
    this.username,
  });

  factory TaskModel.fromJson(Map<String, dynamic> json) => TaskModel(
    id: json['id'] != null ? (json['id'] as num).toInt() : null,
    title: json['title'] ?? '',
    description: json['description'],
    completed: json['completed'] == true,
    username: json['username'],
  );

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    'title': title,
    'description': description,
    'completed': completed,
  };
}
