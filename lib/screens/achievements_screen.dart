import 'package:flutter/material.dart';
import 'package:goalify/models/achievement.dart';
import 'package:goalify/models/user_statistics.dart';
import 'package:goalify/services/achievements_service.dart';
import 'package:goalify/services/firebase_service.dart';

class AchievementsScreen extends StatelessWidget {
  final AchievementsService _achievementsService = AchievementsService();
  final FirebaseService _firebaseService = FirebaseService();

  AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Achievements'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<UserStatistics>(
        stream: _firebaseService.getUserStatistics(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }
          if (!snapshot.hasData) {
            return const Center(child: Text("No statistics available."));
          }

          final stats = snapshot.data!;
          final unlockedAchievements = _achievementsService.getUnlockedAchievements(stats);
          final allAchievements = _achievementsService.achievements;

          return ListView.builder(
            itemCount: allAchievements.length,
            itemBuilder: (context, index) {
              final achievement = allAchievements[index];
              final isUnlocked = unlockedAchievements.any((a) => a.id == achievement.id);

              return ListTile(
                leading: Icon(
                  achievement.icon,
                  color: isUnlocked ? Colors.amber : Colors.grey,
                ),
                title: Text(achievement.title),
                subtitle: Text(achievement.description),
                trailing: isUnlocked ? const Icon(Icons.lock_open) : const Icon(Icons.lock),
              );
            },
          );
        },
      ),
    );
  }
}
