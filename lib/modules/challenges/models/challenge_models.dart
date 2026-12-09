class ChallengeItem {
  const ChallengeItem({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.categoryDisplay,
    required this.durationDays,
    required this.points,
    required this.estimatedSavingKg,
    required this.badge,
    required this.icon,
    required this.tone,
    required this.participants,
    required this.isJoined,
  });

  factory ChallengeItem.fromJson(Map<String, dynamic> json) {
    return ChallengeItem(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      category: json['category'] as String? ?? '',
      categoryDisplay: json['category_display'] as String? ?? '',
      durationDays: (json['duration_days'] as num?)?.toInt() ?? 0,
      points: (json['points'] as num?)?.toInt() ?? 0,
      estimatedSavingKg:
          (json['estimated_saving_kg'] as num?)?.toDouble() ?? 0.0,
      badge: json['badge'] as String?,
      icon: json['icon'] as String? ?? '',
      tone: json['tone'] as String? ?? 'amber',
      participants: (json['participants'] as num?)?.toInt() ?? 0,
      isJoined: json['is_joined'] as bool? ?? false,
    );
  }

  final String id;
  final String title;
  final String description;
  final String category;
  final String categoryDisplay;
  final int durationDays;
  final int points;
  final double estimatedSavingKg;
  final String? badge;
  final String icon;
  final String tone;
  final int participants;
  final bool isJoined;
}

class ChallengeStats {
  const ChallengeStats({
    required this.points,
    required this.streak,
    required this.joined,
    required this.completed,
    required this.badges,
    required this.totalBadges,
  });

  factory ChallengeStats.fromJson(Map<String, dynamic> json) {
    return ChallengeStats(
      points: (json['poin'] as num?)?.toInt() ?? 0,
      streak: (json['streak'] as num?)?.toInt() ?? 0,
      joined: (json['diikuti'] as num?)?.toInt() ?? 0,
      completed: (json['selesai'] as num?)?.toInt() ?? 0,
      badges: (json['lencana'] as num?)?.toInt() ?? 0,
      totalBadges: (json['total_lencana'] as num?)?.toInt() ?? 0,
    );
  }

  final int points;
  final int streak;
  final int joined;
  final int completed;
  final int badges;
  final int totalBadges;
}

class ActiveChallengeProgress {
  const ActiveChallengeProgress({
    required this.participationId,
    required this.challengeId,
    required this.title,
    required this.startedAt,
    required this.doneDays,
    required this.totalDays,
    required this.percent,
    required this.checkedToday,
  });

  factory ActiveChallengeProgress.fromJson(Map<String, dynamic> json) {
    return ActiveChallengeProgress(
      participationId: json['participation_id']?.toString() ?? '',
      challengeId: json['challenge_id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      startedAt: json['started_at']?.toString() ?? '',
      doneDays: (json['done_days'] as num?)?.toInt() ?? 0,
      totalDays: (json['total_days'] as num?)?.toInt() ?? 0,
      percent: (json['percent'] as num?)?.toInt() ?? 0,
      checkedToday: json['checked_today'] as bool? ?? false,
    );
  }

  final String participationId;
  final String challengeId;
  final String title;
  final String startedAt;
  final int doneDays;
  final int totalDays;
  final int percent;
  final bool checkedToday;
}

class UserChallengeProgress {
  const UserChallengeProgress({
    required this.stats,
    required this.streakAtRisk,
    required this.active,
  });

  factory UserChallengeProgress.fromJson(Map<String, dynamic> json) {
    final activeRaw = json['active'];
    return UserChallengeProgress(
      stats: ChallengeStats.fromJson(
        (json['stats'] as Map<String, dynamic>?) ?? const {},
      ),
      streakAtRisk: json['streak_at_risk'] as bool? ?? false,
      active: activeRaw is Map<String, dynamic>
          ? ActiveChallengeProgress.fromJson(activeRaw)
          : null,
    );
  }

  final ChallengeStats stats;
  final bool streakAtRisk;
  final ActiveChallengeProgress? active;
}

class ChallengeBadge {
  const ChallengeBadge({
    required this.id,
    required this.name,
    required this.requirement,
    required this.icon,
    required this.tone,
    required this.earnedAt,
  });

  factory ChallengeBadge.fromJson(Map<String, dynamic> json) {
    return ChallengeBadge(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String? ?? '',
      requirement: json['requirement'] as String? ?? '',
      icon: json['icon'] as String? ?? '',
      tone: json['tone'] as String? ?? 'moss',
      earnedAt: json['earned_at']?.toString(),
    );
  }

  final String id;
  final String name;
  final String requirement;
  final String icon;
  final String tone;
  final String? earnedAt;

  bool get isEarned => earnedAt != null && earnedAt!.isNotEmpty;
}

class CheckInResult {
  const CheckInResult({
    required this.message,
    required this.completed,
    required this.doneDays,
    required this.totalDays,
    required this.percent,
    required this.badgeEarned,
    required this.streakBadges,
    required this.pointsEarned,
    required this.totalPoints,
    required this.streak,
  });

  factory CheckInResult.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] as Map<String, dynamic>?) ?? const {};
    final streakRaw = data['streak_badges'];
    return CheckInResult(
      message: json['message'] as String? ?? 'Check-in berhasil.',
      completed:
          (json['completed'] as bool?) ?? (data['completed'] as bool? ?? false),
      doneDays: (data['done_days'] as num?)?.toInt() ?? 0,
      totalDays: (data['total_days'] as num?)?.toInt() ?? 0,
      percent: (data['percent'] as num?)?.toInt() ?? 0,
      badgeEarned: data['badge_earned'] as String?,
      streakBadges: streakRaw is List
          ? streakRaw.whereType<String>().toList()
          : const [],
      pointsEarned: (data['points_earned'] as num?)?.toInt() ?? 0,
      totalPoints: (data['total_points'] as num?)?.toInt() ?? 0,
      streak: (data['streak'] as num?)?.toInt() ?? 0,
    );
  }

  final String message;
  final bool completed;
  final int doneDays;
  final int totalDays;
  final int percent;
  final String? badgeEarned;
  final List<String> streakBadges;
  final int pointsEarned;
  final int totalPoints;
  final int streak;

  /// Message to show the user, including any newly earned badges.
  String get fullMessage {
    final extras = <String>[
      if (badgeEarned != null) 'Lencana baru: $badgeEarned',
      if (streakBadges.isNotEmpty) 'Lencana streak: ${streakBadges.join(', ')}',
    ];
    return extras.isEmpty ? message : '$message\n${extras.join(' • ')}';
  }
}
