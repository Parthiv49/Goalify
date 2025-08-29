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
      print('DEBUG: Attempting to remove $points points. Current points: ${_stats!.points}');
      _stats!.points -= points;
      if (_stats!.points < 0) {
        _stats!.points = 0;
      }
      print('DEBUG: Points after deduction: ${_stats!.points}');
      await _firebaseService.updateUserGamificationStats(_stats!);
    }
  }

  Future<void> updateStreak() async {
    if (_stats != null) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final lastActivityDate = _stats!.lastActivityDate;
      final lastActivityDay = DateTime(lastActivityDate.year, lastActivityDate.month, lastActivityDate.day);

      if (today.isAfter(lastActivityDay)) {
        if (today.difference(lastActivityDay).inDays == 1) {
          _stats!.streak++;
        } else {
          _stats!.streak = 1; // Reset streak if continuity breaks
        }
        _stats!.lastActivityDate = now;
        await _firebaseService.updateUserGamificationStats(_stats!);
      }
    }
  }
}
