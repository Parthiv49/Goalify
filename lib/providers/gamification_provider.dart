import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:goalify/models/user_gamification_stats.dart';
import 'package:goalify/services/firebase_service.dart';

class GamificationProvider with ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  UserGamificationStats? _stats;

  UserGamificationStats? get stats => _stats;

  GamificationProvider() {
    final user = _auth.currentUser;
    if (user != null) {
      _firebaseService.getUserGamificationStats().listen((stats) {
        _stats = stats;
        notifyListeners();
      });
    }
  }

  Future<void> addPoints(int points) async {
    if (_stats != null) {
      _stats!.points += points;
      await _firebaseService.updateUserGamificationStats(_stats!);
    }
  }

  Future<void> removePoints(int points) async {
    if (_stats != null) {
      _stats!.points -= points;
      if (_stats!.points < 0) {
        _stats!.points = 0;
      }
      await _firebaseService.updateUserGamificationStats(_stats!);
    }
  }

  Future<void> updateStreak() async {
    if (_stats != null) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final lastActivity = DateTime(_stats!.lastActivityDate.year,
          _stats!.lastActivityDate.month, _stats!.lastActivityDate.day);

      if (today.difference(lastActivity).inDays == 1) {
        _stats!.streak++;
      } else if (today.difference(lastActivity).inDays > 1) {
        _stats!.streak = 1;
      }
      _stats!.lastActivityDate = now;
      await _firebaseService.updateUserGamificationStats(_stats!);
    }
  }
}
