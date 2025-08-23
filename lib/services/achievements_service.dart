import 'package:flutter/material.dart';
import 'package:goalify/models/achievement.dart';
import 'package:goalify/models/user_statistics.dart';

class AchievementsService {
  final List<Achievement> _achievements = [
    Achievement(id: 'first_goal', title: 'First Goal', description: 'Create your first goal.', icon: Icons.flag),
    Achievement(id: 'first_task', title: 'First Task', description: 'Complete your first task.', icon: Icons.check),
    Achievement(id: 'goal_completed', title: 'Goal Completed', description: 'Complete a goal.', icon: Icons.emoji_events),
    Achievement(id: 'streak_3', title: '3-Day Streak', description: 'Maintain a 3-day streak.', icon: Icons.local_fire_department),
    Achievement(id: 'streak_7', title: '7-Day Streak', description: 'Maintain a 7-day streak.', icon: Icons.whatshot),
  ];

  List<Achievement> get achievements => _achievements;

  List<Achievement> getUnlockedAchievements(UserStatistics stats) {
    final unlocked = <Achievement>[];
    if (stats.totalGoals > 0) {
      unlocked.add(_achievements[0]);
    }
    if (stats.tasksCompleted > 0) {
      unlocked.add(_achievements[1]);
    }
    if (stats.goalsCompleted > 0) {
      unlocked.add(_achievements[2]);
    }
    if (stats.currentStreak >= 3) {
      unlocked.add(_achievements[3]);
    }
    if (stats.currentStreak >= 7) {
      unlocked.add(_achievements[4]);
    }
    return unlocked;
  }
}
