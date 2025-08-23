import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:goalify/models/goal.dart';
import 'package:goalify/services/ai_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:goalify/providers/gamification_provider.dart';
import 'package:goalify/screens/assessment_test_screen.dart';
import 'package:goalify/widgets/error_dialog.dart';
import 'package:provider/provider.dart';

class GoalProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AIService _aiService = AIService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  List<Goal> _goals = [];
  bool _isLoading = false;
  bool _isGeneratingRoadmap = false;
  bool _isGeneratingSubTasks = false;

  List<Goal> get goals => _goals;
  bool get isLoading => _isLoading;
  bool get isGeneratingRoadmap => _isGeneratingRoadmap;
  bool get isGeneratingSubTasks => _isGeneratingSubTasks;

  void fetchGoals(BuildContext context) {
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
      _isLoading = false;
      notifyListeners();
      showErrorDialog(
        context,
        'Error Fetching Goals',
        'There was an error fetching your goals. Please check your internet connection and try again.',
      );
    });
  }

  Future<void> handleGoalCreation({
    required BuildContext context,
    required String title,
    required String duration,
  }) async {
    try {
      final category = await _aiService.detectCategory(title);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AssessmentTestScreen(
            goalName: title,
            duration: int.parse(duration),
            category: category,
          ),
        ),
      );
    } catch (e) {
      showErrorDialog(
        context,
        'Error Creating Goal',
        'There was an error creating your goal. Please check your internet connection and try again.',
      );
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

    // Add the goal to Firestore. The stream will automatically update the list.
    final docRef =
        await _firestore.collection('goals').add(newGoal.toFirestore());

    // Generate the roadmap in the background
    try {
      final detectedCategory =
          category ?? await _aiService.detectCategory(title);
      final durationInWeeks = (durationInDays / 7).ceil();
      final roadmap = await _aiService.generateRoadmap(
        goalTitle: title,
        duration: '$durationInWeeks weeks',
        category: detectedCategory,
        difficulty: difficulty ?? '1',
      );
      docRef.update({'roadmap': roadmap, 'category': detectedCategory});
    } catch (e) {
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
    }
  }


  Future<void> deleteGoal(BuildContext context, String goalId) async {
    try {
      final goal = _goals.firstWhere((g) => g.id == goalId);
      int completedTasks = 0;
      for (var week in goal.roadmap) {
        for (var task in week['tasks']) {
          if (task['isCompleted']) {
            completedTasks++;
          }
        }
      }
      final gamificationProvider =
          Provider.of<GamificationProvider>(context, listen: false);
      gamificationProvider.removePoints(completedTasks * 5);
      await _firestore.collection('goals').doc(goalId).delete();
      fetchGoals(context); // Refresh the list
    } catch (e) {
      showErrorDialog(
        context,
        'Error Deleting Goal',
        'There was an error deleting your goal. Please try again.',
      );
    }
  }

  Future<void> undoDelete(BuildContext context, Goal goal) async {
    try {
      await _firestore.collection('goals').add(goal.toFirestore());
      fetchGoals(context); // Refresh the list
    } catch (e) {
      showErrorDialog(
        context,
        'Error Undoing Delete',
        'There was an error undoing the delete. Please try again.',
      );
    }
  }

  Future<void> togglePinStatus(BuildContext context, String goalId) async {
    try {
      final docRef = _firestore.collection('goals').doc(goalId);
      final doc = await docRef.get();
      if (doc.exists) {
        await docRef.update({'isPinned': !doc['isPinned']});
      }
    } catch (e) {
      showErrorDialog(
        context,
        'Error Toggling Pin Status',
        'There was an error toggling the pin status. Please try again.',
      );
    }
  }

  Future<void> updateProgress(BuildContext context, String goalId, double progress) async {
    try {
      await _firestore.collection('goals').doc(goalId).update({
        'progress': progress,
      });
    } catch (e) {
      showErrorDialog(
        context,
        'Error Updating Progress',
        'There was an error updating your progress. Please try again.',
      );
    }
  }


  Future<void> extendTimeline(BuildContext context, String goalId) async {
    try {
      final docRef = _firestore.collection('goals').doc(goalId);
      final doc = await docRef.get();
      if (doc.exists) {
        final goal = Goal.fromFirestore(doc);
        final newEndDate = goal.endDate.add(const Duration(days: 7));
        await docRef.update({'endDate': Timestamp.fromDate(newEndDate)});
      }
    } catch (e) {
      showErrorDialog(
        context,
        'Error Extending Timeline',
        'There was an error extending the timeline. Please try again.',
      );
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
      // Since this can be called from a background process, we might not have a context.
      // Consider logging this error instead of showing a dialog.
    } finally {
      _isGeneratingRoadmap = false;
      notifyListeners();
    }
  }

  Future<void> adjustDifficulty(BuildContext context, String goalId, int difficulty) async {
    try {
      final docRef = _firestore.collection('goals').doc(goalId);
      await docRef.update({'difficulty': difficulty});
      // After updating the difficulty, we need to regenerate the roadmap
      // to reflect the new difficulty level.
      await adjustRoadmap(goalId, newDifficulty: difficulty.toString());
    } catch (e) {
      showErrorDialog(
        context,
        'Error Adjusting Difficulty',
        'There was an error adjusting the difficulty. Please try again.',
      );
    }
  }

  void _checkForRoadmapAdjustment(BuildContext context, Goal goal) {
    final now = DateTime.now();
    if (goal.lastRoadmapSuggestionDate != null &&
        now.difference(goal.lastRoadmapSuggestionDate!).inDays < 7) {
      return;
    }

    final totalDuration = goal.endDate.difference(goal.createdAt.toDate()).inDays;
    if (totalDuration == 0) return;

    final elapsedDuration = now.difference(goal.createdAt.toDate()).inDays;
    final timeProgress = elapsedDuration / totalDuration;
    final taskProgress = goal.progress;

    if (timeProgress > 0.25) {
      if (taskProgress > timeProgress + 0.2) {
        _showRoadmapAdjustmentDialog(
          context,
          goal.id,
          'You are ahead of schedule!',
          'You are completing tasks faster than planned. Would you like to increase the difficulty of your roadmap?',
          goal.difficulty < 5 ? goal.difficulty + 1 : 5,
        );
      } else if (taskProgress < timeProgress - 0.2) {
        _showRoadmapAdjustmentDialog(
          context,
          goal.id,
          'You are falling behind!',
          'You are completing tasks slower than planned. Would you like to decrease the difficulty of your roadmap?',
          goal.difficulty > 1 ? goal.difficulty - 1 : 1,
        );
      }
    }
  }

  void _showRoadmapAdjustmentDialog(
    BuildContext context,
    String goalId,
    String title,
    String content,
    int newDifficulty,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('No, thanks'),
          ),
          TextButton(
            onPressed: () {
              adjustDifficulty(context, goalId, newDifficulty);
              _firestore.collection('goals').doc(goalId).update({
                'lastRoadmapSuggestionDate': Timestamp.now(),
              });
              Navigator.pop(context);
            },
            child: const Text('Yes, adjust'),
          ),
        ],
      ),
    );
  }

  Future<void> generateSubTasks(
    String goalId,
    int weekIndex,
    int taskIndex,
  ) async {
    _isGeneratingSubTasks = true;
    notifyListeners();
    try {
      final docRef = _firestore.collection('goals').doc(goalId);
      final doc = await docRef.get();
      if (doc.exists) {
        final goal = Goal.fromFirestore(doc);
        final roadmap = List<Map<String, dynamic>>.from(goal.roadmap);
        final tasks = List<Map<String, dynamic>>.from(
          roadmap[weekIndex]['tasks'],
        );
        final task = tasks[taskIndex];
        var subTasks =
            await _aiService.generateSubTasks(goal.title, task['task']);
        task['subTasks'] = subTasks;
        await docRef.update({'roadmap': roadmap});
        Future.microtask(notifyListeners);
      }
    } catch (e) {
      // Since this can be called from a background process, we might not have a context.
      // Consider logging this error instead of showing a dialog.
    } finally {
      _isGeneratingSubTasks = false;
      notifyListeners();
    }
  }

  Future<void> toggleSubTaskCompletion(
    BuildContext context,
    String goalId,
    int weekIndex,
    int taskIndex,
    int subTaskIndex,
  ) async {
    final docRef = _firestore.collection('goals').doc(goalId);
    final doc = await docRef.get();
    if (!doc.exists) return;

    final goal = Goal.fromFirestore(doc);
    final roadmap = List<Map<String, dynamic>>.from(goal.roadmap);
    final tasks = List<Map<String, dynamic>>.from(
      roadmap[weekIndex]['tasks'],
    );
    final task = tasks[taskIndex];
    final subTasks = List<Map<String, dynamic>>.from(task['subTasks']);
    final subTask = subTasks[subTaskIndex];
    final isCompleted = !subTask['isCompleted'];
    subTask['isCompleted'] = isCompleted;
    if (isCompleted) {
      subTask['wasCompleted'] = true;
    }
    task['subTasks'] = subTasks;

    // Recalculate parent task and overall goal progress
    _recalculateProgress(goal, roadmap);

    // Instantly update the UI
    notifyListeners();

    try {
      await docRef.update({
        'roadmap': roadmap,
        'progress': goal.progress,
      });

      if (isCompleted) {
        final gamificationProvider =
            Provider.of<GamificationProvider>(context, listen: false);
        gamificationProvider.addPoints(5); // Award 5 points per sub-task
        gamificationProvider.updateStreak();
      }
      _checkForRoadmapAdjustment(context, goal);
    } catch (e) {
      // If the update fails, revert the change and show an error
      subTask['isCompleted'] = !isCompleted;
      _recalculateProgress(goal, roadmap);
      notifyListeners();
      showErrorDialog(
        context,
        'Error Toggling Sub-Task Completion',
        'There was an error toggling the sub-task completion. Please try again.',
      );
    }
  }

  void _recalculateProgress(Goal goal, List<Map<String, dynamic>> roadmap) {
    int totalTasks = 0;
    int completedTasks = 0;

    for (var week in roadmap) {
      for (var task in week['tasks']) {
        final subTasks = task['subTasks'] as List?;
        if (subTasks != null && subTasks.isNotEmpty) {
          totalTasks += subTasks.where((st) => !(st['isOptional'] ?? false)).length;
          completedTasks += subTasks.where((st) => st['isCompleted'] && !(st['isOptional'] ?? false)).length;
        } else {
          totalTasks++;
          if (task['isCompleted']) {
            completedTasks++;
          }
        }
      }
    }

    goal.progress = totalTasks > 0 ? completedTasks / totalTasks : 0.0;
  }

  Future<List<Map<String, dynamic>>> getResourceRecommendations(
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
        final task = tasks[taskIndex];
        return await _aiService.getResourceRecommendations(
            goal.title, task['task']);
      }
    } catch (e, s) {
      // Since this can be called from a background process, we might not have a context.
      // Consider logging this error instead of showing a dialog.
      print('Error fetching resource recommendations: $e');
      print(s);
    }
    return [];
  }
}
