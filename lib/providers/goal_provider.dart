import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:goalify/models/goal.dart';
import 'package:goalify/services/ai_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:goalify/screens/mock_test_screen.dart';

class GoalProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AIService _aiService = AIService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  List<Goal> _goals = [];
  bool _isLoading = false;
  bool _isGeneratingRoadmap = false;

  List<Goal> get goals => _goals;
  bool get isLoading => _isLoading;
  bool get isGeneratingRoadmap => _isGeneratingRoadmap;

  void fetchGoals() {
    final user = _auth.currentUser;
    if (user == null) {
      _goals = [];
      Future.microtask(notifyListeners);
      return;
    }

    _isLoading = true;
    Future.microtask(notifyListeners);

    _firestore
        .collection('goals')
        .where('userId', isEqualTo: user.uid)
        .snapshots()
        .listen((snapshot) {
      _goals = snapshot.docs.map((doc) => Goal.fromFirestore(doc)).toList();
      _goals.sort((a, b) {
        if (a.isPinned && !b.isPinned) {
          return -1;
        } else if (!a.isPinned && b.isPinned) {
          return 1;
        } else {
          return b.createdAt.compareTo(a.createdAt);
        }
      });
      _isLoading = false;
      Future.microtask(notifyListeners);
    }, onError: (error) {
      print('Error fetching goals: $error');
      _isLoading = false;
      notifyListeners();
    });
  }

  Future<void> handleGoalCreation({
    required BuildContext context,
    required String title,
    required String duration,
  }) async {
    try {
      final category = await _aiService.detectCategory(title);
      if (category.trim().toLowerCase() == 'study') {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MockTestScreen(
              goalName: title,
              duration: int.parse(duration),
              category: category,
            ),
          ),
        );
      } else {
        await addGoal(
          title: title,
          duration: duration,
        );
        Navigator.pop(context);
      }
    } catch (e) {
      print('Error handling goal creation: $e');
      // Handle error, maybe show a dialog or a different screen
    }
  }

  Future<void> addGoal({
    required String title,
    required String duration,
    String? difficulty,
    String? category,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final durationInDays =
        int.tryParse(duration.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    final now = DateTime.now();
    final endDate = now.add(Duration(days: durationInDays));

    // Create a new goal with a placeholder roadmap
    final newGoal = Goal(
      id: '', // Firestore will generate an ID
      title: title,
      duration: duration,
      endDate: endDate,
      category: category ?? 'Others', // Placeholder
      roadmap: [
        {"title": "Generating Roadmap...", "tasks": []}
      ],
      userId: user.uid,
      createdAt: Timestamp.now(),
      difficulty: int.tryParse(difficulty ?? '1') ?? 1,
    );

    // Add the goal to Firestore and then fetch the updated list
    final docRef = await _firestore.collection('goals').add(newGoal.toFirestore());
    fetchGoals(); // Refresh the list

    // Generate the roadmap in the background
    final detectedCategory = category ?? await _aiService.detectCategory(title);
    _aiService.generateRoadmap(
      goalTitle: title,
      duration: '$durationInDays days',
      category: detectedCategory,
      difficulty: difficulty ?? '1',
    ).then((roadmap) {
      docRef.update({'roadmap': roadmap, 'category': detectedCategory});
    }).catchError((e, stackTrace) {
      print('AI service failed, using fallback: $e');
      print(stackTrace);
      docRef.update({
        'roadmap': [
          {
            "title": "Getting Started",
            "tasks": [
              {"task": "Failed to generate roadmap.", "isCompleted": true}
            ]
          }
        ],
      });
    });
  }


  Future<void> deleteGoal(String goalId) async {
    try {
      await _firestore.collection('goals').doc(goalId).delete();
      fetchGoals(); // Refresh the list
    } catch (e) {
      print('Error deleting goal: $e');
    }
  }

  Future<void> undoDelete(Goal goal) async {
    try {
      await _firestore.collection('goals').add(goal.toFirestore());
      fetchGoals(); // Refresh the list
    } catch (e) {
      print('Error undoing delete: $e');
    }
  }

  Future<void> togglePinStatus(String goalId) async {
    try {
      final docRef = _firestore.collection('goals').doc(goalId);
      final doc = await docRef.get();
      if (doc.exists) {
        await docRef.update({'isPinned': !doc['isPinned']});
      }
    } catch (e) {
      print('Error toggling pin status: $e');
    }
  }

  Future<void> updateProgress(String goalId, double progress) async {
    try {
      await _firestore.collection('goals').doc(goalId).update({
        'progress': progress,
      });
    } catch (e) {
      print('Error updating progress: $e');
    }
  }

  Future<void> toggleTaskCompletion(
    String goalId,
    int weekIndex,
    int taskIndex,
  ) async {
    try {
      final docRef = _firestore.collection('goals').doc(goalId);
      final doc = await docRef.get();
      if (doc.exists) {
        final goal = Goal.fromFirestore(doc);
        final roadmap = List<Map<String, dynamic>>.from(goal.roadmap);
        final tasks = List<Map<String, dynamic>>.from(
          roadmap[weekIndex]['tasks'],
        );
        tasks[taskIndex]['isCompleted'] = !tasks[taskIndex]['isCompleted'];
        roadmap[weekIndex]['tasks'] = tasks;
        await docRef.update({'roadmap': roadmap});
        Future.microtask(notifyListeners);
      }
    } catch (e) {
      print('Error toggling task completion: $e');
    }
  }

  Future<void> extendTimeline(String goalId) async {
    try {
      final docRef = _firestore.collection('goals').doc(goalId);
      final doc = await docRef.get();
      if (doc.exists) {
        final goal = Goal.fromFirestore(doc);
        final newEndDate = goal.endDate.add(const Duration(days: 7));
        await docRef.update({'endDate': Timestamp.fromDate(newEndDate)});
      }
    } catch (e) {
      print('Error extending timeline: $e');
    }
  }

  Future<void> adjustRoadmap(String goalId, {String? newDifficulty}) async {
    _isGeneratingRoadmap = true;
    notifyListeners();
    try {
      final docRef = _firestore.collection('goals').doc(goalId);
      final doc = await docRef.get();
      if (doc.exists) {
        final goal = Goal.fromFirestore(doc);
        final remainingDays = goal.endDate.difference(DateTime.now()).inDays;
        final remainingWeeks = (remainingDays / 7).ceil();
        final newRoadmap = await _aiService.generateRoadmap(
          goalTitle: goal.title,
          duration: '$remainingWeeks weeks',
          category: goal.category,
          difficulty: newDifficulty ?? goal.difficulty.toString(),
        );
        await docRef.update({'roadmap': newRoadmap});
      }
    } catch (e) {
      print('Error adjusting roadmap: $e');
    } finally {
      _isGeneratingRoadmap = false;
      notifyListeners();
    }
  }

  Future<void> adjustDifficulty(String goalId, int difficulty) async {
    try {
      final docRef = _firestore.collection('goals').doc(goalId);
      await docRef.update({'difficulty': difficulty});
      // After updating the difficulty, we need to regenerate the roadmap
      // to reflect the new difficulty level.
      await adjustRoadmap(goalId, newDifficulty: difficulty.toString());
    } catch (e) {
      print('Error adjusting difficulty: $e');
    }
  }
}
