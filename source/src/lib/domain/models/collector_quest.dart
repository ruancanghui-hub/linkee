/// 每日 / 每周任务进度
class CollectorQuestState {
  const CollectorQuestState({
    required this.id,
    required this.title,
    required this.target,
    this.progress = 0,
    required this.xpReward,
    this.claimed = false,
  });

  final String id;
  final String title;
  final int target;
  final int progress;
  final int xpReward;
  final bool claimed;

  bool get isComplete => progress >= target;

  CollectorQuestState copyWith({
    int? progress,
    bool? claimed,
  }) {
    return CollectorQuestState(
      id: id,
      title: title,
      target: target,
      progress: progress ?? this.progress,
      xpReward: xpReward,
      claimed: claimed ?? this.claimed,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'target': target,
        'progress': progress,
        'xpReward': xpReward,
        'claimed': claimed,
      };

  factory CollectorQuestState.fromJson(Map<String, dynamic> json) {
    return CollectorQuestState(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      target: json['target'] as int? ?? 1,
      progress: json['progress'] as int? ?? 0,
      xpReward: json['xpReward'] as int? ?? 0,
      claimed: json['claimed'] as bool? ?? false,
    );
  }
}
