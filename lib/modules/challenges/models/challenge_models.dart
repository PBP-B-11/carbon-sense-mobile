// Data classes for the Eco-Challenges API. Each one has a `fromJson` factory
// that turns the server's JSON into an object. Only the fields the app shows
// are kept; the server sends a few more that are ignored.

/// One challenge in the catalogue.
class ChallengeItem {
  const ChallengeItem({
    required this.id,
    required this.title,
    required this.description,
    required this.durationDays,
    required this.points,
    required this.estimatedSavingKg,
    required this.badge,
    required this.icon,
    required this.participants,
    required this.isJoined,
  });

  factory ChallengeItem.fromJson(Map<String, dynamic> json) {
    return ChallengeItem(
      id: json['id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      durationDays: (json['duration_days'] as num?)?.toInt() ?? 0,
      points: (json['points'] as num?)?.toInt() ?? 0,
      estimatedSavingKg:
          (json['estimated_saving_kg'] as num?)?.toDouble() ?? 0.0,
      badge: json['badge'] as String?,
      icon: json['icon'] as String? ?? '',
      participants: (json['participants'] as num?)?.toInt() ?? 0,
      isJoined: json['is_joined'] as bool? ?? false,
    );
  }

  final String id;
  final String title;
  final String description;
  final int durationDays;
  final int points;
  final double estimatedSavingKg;

  /// Name of the badge earned by finishing the challenge (null if none).
  final String? badge;

  /// Icon name from the server, see `challengeIconData`.
  final String icon;

  final int participants;
  final bool isJoined;

  /// A copy with a different join state. Used for optimistic updates.
  ChallengeItem copyWith({int? participants, bool? isJoined}) {
    return ChallengeItem(
      id: id,
      title: title,
      description: description,
      durationDays: durationDays,
      points: points,
      estimatedSavingKg: estimatedSavingKg,
      badge: badge,
      icon: icon,
      participants: participants ?? this.participants,
      isJoined: isJoined ?? this.isJoined,
    );
  }
}

/// Totals shown at the top of the page.
class ChallengeStats {
  const ChallengeStats({required this.points, required this.streak});

  factory ChallengeStats.fromJson(Map<String, dynamic> json) {
    return ChallengeStats(
      points: (json['poin'] as num?)?.toInt() ?? 0,
      streak: (json['streak'] as num?)?.toInt() ?? 0,
    );
  }

  final int points;

  /// Days in a row with a check-in.
  final int streak;
}

/// The challenge the user is doing right now.
class ActiveChallengeProgress {
  const ActiveChallengeProgress({
    required this.challengeId,
    required this.title,
    required this.doneDays,
    required this.totalDays,
    required this.percent,
    required this.checkedToday,
  });

  factory ActiveChallengeProgress.fromJson(Map<String, dynamic> json) {
    return ActiveChallengeProgress(
      challengeId: json['challenge_id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      doneDays: (json['done_days'] as num?)?.toInt() ?? 0,
      totalDays: (json['total_days'] as num?)?.toInt() ?? 0,
      percent: (json['percent'] as num?)?.toInt() ?? 0,
      checkedToday: json['checked_today'] as bool? ?? false,
    );
  }

  final String challengeId;
  final String title;

  /// Number of check-ins so far (not calendar days).
  final int doneDays;
  final int totalDays;
  final int percent;
  final bool checkedToday;

  /// The state right after today's check-in, worked out locally so the screen
  /// can react before the server answers. The server stays the source of truth
  /// and replaces this on the next load.
  ActiveChallengeProgress afterCheckIn() {
    final done = totalDays > 0 ? (doneDays + 1).clamp(0, totalDays) : doneDays;
    return ActiveChallengeProgress(
      challengeId: challengeId,
      title: title,
      doneDays: done,
      totalDays: totalDays,
      percent: totalDays > 0
          ? (done * 100 / totalDays).round().clamp(0, 100)
          : percent,
      checkedToday: true,
    );
  }
}

/// Everything about the signed-in user: totals plus the active challenge.
class UserChallengeProgress {
  const UserChallengeProgress({
    required this.stats,
    required this.streakAtRisk,
    required this.active,
  });

  factory UserChallengeProgress.fromJson(Map<String, dynamic> json) {
    final activeJson = json['active'];
    return UserChallengeProgress(
      stats: ChallengeStats.fromJson(
        (json['stats'] as Map<String, dynamic>?) ?? const {},
      ),
      streakAtRisk: json['streak_at_risk'] as bool? ?? false,
      active: activeJson is Map<String, dynamic>
          ? ActiveChallengeProgress.fromJson(activeJson)
          : null,
    );
  }

  final ChallengeStats stats;

  /// True when today's check-in is needed to keep the streak alive.
  final bool streakAtRisk;

  /// Null when the user has no active challenge.
  final ActiveChallengeProgress? active;

  /// A copy with another [active] challenge (null = none). Optimistic updates.
  UserChallengeProgress withActive(
    ActiveChallengeProgress? active, {
    bool? streakAtRisk,
  }) {
    return UserChallengeProgress(
      stats: stats,
      streakAtRisk: streakAtRisk ?? this.streakAtRisk,
      active: active,
    );
  }
}

/// A badge the user can earn.
class ChallengeBadge {
  const ChallengeBadge({
    required this.name,
    required this.requirement,
    required this.icon,
    required this.earnedAt,
  });

  factory ChallengeBadge.fromJson(Map<String, dynamic> json) {
    return ChallengeBadge(
      name: json['name'] as String? ?? '',
      requirement: json['requirement'] as String? ?? '',
      icon: json['icon'] as String? ?? '',
      earnedAt: json['earned_at']?.toString(),
    );
  }

  final String name;

  /// How to earn it, e.g. "Check-in 7 hari berturut-turut".
  final String requirement;
  final String icon;

  /// When the user earned it; null while it is still locked.
  final String? earnedAt;

  bool get isEarned => earnedAt != null && earnedAt!.isNotEmpty;
}

/// Server reply to a check-in.
class CheckInResult {
  const CheckInResult({
    required this.message,
    required this.badgeEarned,
    required this.streakBadges,
  });

  factory CheckInResult.fromJson(Map<String, dynamic> json) {
    // The check-in already succeeded on the server, so an unexpected shape
    // must never throw here: fall back to defaults instead.
    final rawData = json['data'];
    final data = rawData is Map<String, dynamic> ? rawData : const {};
    final message = json['message'];
    final badgeEarned = data['badge_earned'];
    final streakBadges = data['streak_badges'];
    return CheckInResult(
      message: message is String && message.isNotEmpty
          ? message
          : 'Check-in berhasil.',
      badgeEarned: badgeEarned is String && badgeEarned.isNotEmpty
          ? badgeEarned
          : null,
      streakBadges: streakBadges is List
          ? streakBadges.whereType<String>().toList()
          : const [],
    );
  }

  final String message;

  /// Badge unlocked by finishing the challenge (null if none).
  final String? badgeEarned;

  /// Badges unlocked by the streak (e.g. "Hijau 7 hari").
  final List<String> streakBadges;

  /// Message to show the user, including any newly earned badges.
  String get fullMessage {
    final extras = <String>[
      if (badgeEarned != null) 'Lencana baru: $badgeEarned',
      if (streakBadges.isNotEmpty) 'Lencana streak: ${streakBadges.join(', ')}',
    ];
    return extras.isEmpty ? message : '$message\n${extras.join(' • ')}';
  }
}
