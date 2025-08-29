class UserGamificationStats {
  final String userId;
  int points;
  int streak;
  DateTime lastActivityDate;

  UserGamificationStats({
    required this.userId,
    this.points = 0,
    this.streak = 0,
    required this.lastActivityDate,
  });

  factory UserGamificationStats.fromMap(Map<String, dynamic> data) {
    return UserGamificationStats(
      userId: data['userId'],
      points: data['points'] ?? 0,
      streak: data['streak'] ?? 0,
      lastActivityDate: data['lastActivityDate'].toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'points': points,
      'streak': streak,
      'lastActivityDate': lastActivityDate,
    };
  }
}
