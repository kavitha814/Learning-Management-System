class LessonEntity {
  final String id;
  final String title;
  final String description;
  final String duration;
  final String videoUrl;
  final bool isCompleted;

  const LessonEntity({
    required this.id,
    required this.title,
    required this.description,
    required this.duration,
    required this.videoUrl,
    this.isCompleted = false,
  });

  LessonEntity copyWith({
    String? id,
    String? title,
    String? description,
    String? duration,
    String? videoUrl,
    bool? isCompleted,
  }) {
    return LessonEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      duration: duration ?? this.duration,
      videoUrl: videoUrl ?? this.videoUrl,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}
