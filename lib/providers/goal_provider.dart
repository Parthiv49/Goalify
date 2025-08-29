import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:goalify/models/goal.dart';
import 'package:goalify/services/ai_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:goalify/providers/gamification_provider.dart';
import 'package:goalify/screens/assessment_test_screen.dart';
import 'package:goalify/widgets/error_dialog.dart';
import 'dart:async'; // Import for StreamSubscription
import 'package:provider/provider.dart';
import 'package:goalify/screens/mainnavigation_screen.dart'; // Added for navigation

class GoalProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AIService _aiService = AIService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  List<Goal> _goals = [];
  bool _isLoading = false;
  bool _isGeneratingRoadmap = false;
  bool _isGeneratingSubTasks = false;
  StreamSubscription<QuerySnapshot>? _goalSubscription; // To manage the Firestore stream subscription

  List<Goal> get goals => _goals;
  bool get isLoading => _isLoading;
  bool get isGeneratingRoadmap => _isGeneratingRoadmap;
  bool get isGeneratingSubTasks => _isGeneratingSubTasks;

  void fetchGoals(BuildContext context) {
    print('DEBUG: fetchGoals called');
    final user = _auth.currentUser;
    if (user == null) {
      _goals = [];
      _goalSubscription?.cancel(); // Cancel existing subscription if user logs out
      _goalSubscription = null; // Clear the subscription
      Future.microtask(notifyListeners);
      print('DEBUG: User is null, goals cleared.');
      return;
    }

    // If already subscribed, no need to re-subscribe or show loading again
    if (_goalSubscription != null) {
      return;
    }

    _isLoading = true; // Set to true only for the initial subscription
    Future.microtask(notifyListeners);

    _goalSubscription = _firestore
        .collection('goals')
        .where('userId', isEqualTo: user.uid)
        .snapshots()
        .listen((snapshot) {
      // Filter goals in the app to include only non-deleted ones
      _goals = snapshot.docs
          .map((doc) => Goal.fromFirestore(doc))
          .where((goal) => !goal.isDeleted && !goal.isCompletedGoal) // Filter out deleted and completed goals
          .toList();
      _goals.sort((a, b) {
        if (a.isPinned && !b.isPinned) {
          return -1;
        } else if (!a.isPinned && b.isPinned) {
          return 1;
        } else {
          return b.createdAt.compareTo(a.createdAt);
        }
      });

      // Only set _isLoading to false after the first data is received
      if (_isLoading) { // Check if it's still in loading state
        _isLoading = false;
      }
      Future.microtask(notifyListeners); // Use Future.microtask to ensure UI updates after state changes
      print('DEBUG: Goals fetched: ${_goals.length} goals. First goal: ${_goals.isNotEmpty ? _goals.first.title : 'N/A'}');
    }, onError: (error) {
      _isLoading = false; // Set to false on error
      notifyListeners();
      print('DEBUG: Error fetching goals: $error');
      showErrorDialog(
        context,
        'Error Fetching Goals',
        'There was an error fetching your goals. Please check your internet connection and try again.',
      );
    });
  }

  @override
  void dispose() {
    _goalSubscription?.cancel(); // Cancel the subscription when the provider is disposed
    super.dispose();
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
    notifyListeners(); // Ensure UI updates after adding a goal
  }

  Future<void> addGoal({
    required BuildContext context,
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
    print('DEBUG: Goal added to Firestore with ID: ${docRef.id}');

    // Award 10 points for goal creation (re-adding this)
    final gamificationProvider =
        Provider.of<GamificationProvider>(context, listen: false);
    gamificationProvider.addPoints(10);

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
      print('Error generating roadmap: $e'); // Added logging for diagnosis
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
    notifyListeners(); // Ensure UI updates after adding a goal
  }


  Future<void> archiveGoal(BuildContext context, String goalId) async {
    try {
      final docRef = _firestore.collection('goals').doc(goalId);
      final doc = await docRef.get();

      if (!doc.exists) {
        throw Exception('Goal not found');
      }

      final goal = Goal.fromFirestore(doc);
      // Only deduct points if the goal was not already completed and being archived
      if (!goal.isCompletedGoal) {
        int completedSubTasks = 0;
        for (var week in goal.roadmap) {
          for (var task in week['tasks']) {
            final subTasks = task['subTasks'] as List?;
            if (subTasks != null && subTasks.isNotEmpty) {
              completedSubTasks += subTasks.where((st) => st['isCompleted'] == true).length;
            } else if (task['isCompleted'] == true) {
              completedSubTasks++;
            }
          }
        }
        print('DEBUG: Archiving goal $goalId. Completed sub-tasks: $completedSubTasks. Deducting ${completedSubTasks * 5} points.');
        final gamificationProvider =
            Provider.of<GamificationProvider>(context, listen: false);
        gamificationProvider.removePoints(completedSubTasks * 5);
      }
      await docRef.update({'isCompletedGoal': true}); // Mark as completed for history
      fetchGoals(context); // Refresh the main goal list
      notifyListeners(); // Notify listeners for history screen
    } catch (e) {
      showErrorDialog(
        context,
        'Error Archiving Goal',
        'There was an error archiving your goal. Please try again.',
      );
    }
  }

  Future<void> unarchiveGoal(BuildContext context, String goalId) async {
    try {
      final docRef = _firestore.collection('goals').doc(goalId);
      final doc = await docRef.get();

      if (!doc.exists) {
        throw Exception('Goal not found');
      }

      final goal = Goal.fromFirestore(doc);
      // Only add points if the goal was completed and being unarchived
      if (goal.isCompletedGoal) {
        int completedSubTasks = 0;
        for (var week in goal.roadmap) {
          for (var task in week['tasks']) {
            final subTasks = task['subTasks'] as List?;
            if (subTasks != null && subTasks.isNotEmpty) {
              completedSubTasks += subTasks.where((st) => st['isCompleted'] == true).length;
            } else if (task['isCompleted'] == true) {
              completedSubTasks++;
            }
          }
        }
        print('DEBUG: Unarchiving goal $goalId. Completed sub-tasks: $completedSubTasks. Adding ${completedSubTasks * 5} points.');
        final gamificationProvider =
            Provider.of<GamificationProvider>(context, listen: false);
        gamificationProvider.addPoints(completedSubTasks * 5);
      }
      await docRef.update({'isCompletedGoal': false}); // Mark as not completed
      fetchGoals(context); // Refresh the main goal list
      notifyListeners(); // Notify listeners for history screen
    } catch (e) {
      showErrorDialog(
        context,
        'Error Unarchiving Goal',
        'There was an error unarchiving the goal. Please try again.',
      );
    }
  }

  Future<void> markGoalAsDeleted(BuildContext context, String goalId) async {
    try {
      await _firestore.collection('goals').doc(goalId).update({
        'isDeleted': true,
        'isCompletedGoal': false, // A deleted goal is no longer a completed goal
      });
      fetchGoals(context); // Refresh the main goal list
      notifyListeners();
    } catch (e) {
      showErrorDialog(
        context,
        'Error Marking Goal as Deleted',
        'There was an error marking the goal as deleted. Please try again.',
      );
    }
  }

  Future<void> unmarkGoalAsDeleted(BuildContext context, String goalId) async {
    try {
      await _firestore.collection('goals').doc(goalId).update({
        'isDeleted': false,
        'isCompletedGoal': false, // When un-deleting, it's no longer a completed goal until progress is 100% again
      });
      fetchGoals(context); // Refresh the main goal list
      notifyListeners();
    } catch (e) {
      showErrorDialog(
        context,
        'Error Unmarking Goal as Deleted',
        'There was an error unmarking the goal as deleted. Please try again.',
      );
    }
  }

  // New method to handle post-task assessment
  // New method to handle post-task assessment (now for parent tasks)
  // New method to handle assessment sub-task completion
  // New method to handle assessment task completion (now for major tasks)
  Future<void> handleAssessmentTaskCompletion({
    required BuildContext context,
    required String goalId,
    required int weekIndex,
    required int taskIndex,
    required String taskTitle, // This is the assessment task title
    required String goalName,
    required String category,
  }) async {
    final gamificationProvider =
        Provider.of<GamificationProvider>(context, listen: false);

    final docRef = _firestore.collection('goals').doc(goalId);
    final doc = await docRef.get();
    if (!doc.exists) return;

    final goal = Goal.fromFirestore(doc);
    final roadmap = List<Map<String, dynamic>>.from(goal.roadmap);
    final tasks = List<Map<String, dynamic>>.from(
      roadmap[weekIndex]['tasks'],
    );
    final task = tasks[taskIndex]; // This is the assessment task

    // Get all regular tasks for the current week to use as related topics
    final List<String> relatedTopics = tasks
        .where((t) => !(t['isAssessment'] ?? false))
        .map<String>((t) => t['task'] as String)
        .toList();

    // Navigate to the AssessmentTestScreen and wait for a result (score)
    final double? score = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AssessmentTestScreen(
          goalName: goalName,
          category: category,
          isPostTaskAssessment: true,
          goalId: goalId,
          weekIndex: weekIndex,
          taskIndex: taskIndex,
          subTaskTitle: taskTitle, // Use assessment task title for questions
          relatedTopics: relatedTopics, // Pass related topics
        ),
      ),
    );

    if (score != null) {
      double currentHighestScore = task['highestAssessmentScore'] ?? 0.0;
      int currentPointsAwarded = task['pointsAwarded'] ?? 0;

      // Only update if the new score is higher
      if (score > currentHighestScore) {
        // Deduct previous points if any, before adding new ones
        if (currentPointsAwarded > 0) {
          gamificationProvider.removePoints(currentPointsAwarded);
        }

        int pointsAwarded = (score * 20).round(); // Points for assessment task
        gamificationProvider.addPoints(pointsAwarded);
        gamificationProvider.updateStreak();

        task['highestAssessmentScore'] = score;
        task['pointsAwarded'] = pointsAwarded;
      }

      // Mark assessment task as completed only if score >= 60%
      if (score >= 0.6) {
        task['isCompleted'] = true;
        task['wasCompleted'] = true;
      } else {
        task['isCompleted'] = false;
        task['wasCompleted'] = false;
      }

      // Update the roadmap in Firestore
      await docRef.update({
        'roadmap': roadmap,
      });
      _recalculateProgress(goal, roadmap); // Recalculate overall goal progress
      notifyListeners();

      // Show a confirmation dialog
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(score >= 0.6 ? 'Assessment Passed!' : 'Assessment Failed!'),
          content: Text(
              'You scored ${(score * 100).round()}%.\n'
              '${score >= 0.6 ? 'You earned ${task['pointsAwarded']} points.' : 'You need at least 60% to complete this assessment.'}'
              '${score < 0.6 ? '\nWould you like to retest?' : ''}'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // Close dialog
                if (score < 0.6) {
                  // If failed, offer retest
                  handleAssessmentTaskCompletion(
                    context: context,
                    goalId: goalId,
                    weekIndex: weekIndex,
                    taskIndex: taskIndex,
                    taskTitle: taskTitle,
                    goalName: goalName,
                    category: category,
                  );
                }
                // If passed or "Later" is chosen, just close the dialog and stay on current screen
              },
              child: Text(score < 0.6 ? 'Retest' : 'OK'),
            ),
            if (score < 0.6)
              TextButton(
                onPressed: () {
                  Navigator.pop(context); // Close dialog, but stay on current screen
                },
                child: const Text('Later'),
              ),
          ],
        ),
      );
    } else {
      // Assessment was cancelled or failed
      showErrorDialog(
        context,
        'Assessment Cancelled',
        'The assessment was cancelled or failed to load questions. No points were awarded.',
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
    final currentTask = tasks[taskIndex]; // Renamed to currentTask
    final isCurrentlyCompleted = currentTask['isCompleted'] ?? false; // Now checking major task completion
    final gamificationProvider = Provider.of<GamificationProvider>(context, listen: false);

    if (currentTask['isAssessment'] ?? false) {
      // If it's an assessment task, trigger the assessment flow
      if (!isCurrentlyCompleted) {
        await handleAssessmentTaskCompletion(
          context: context,
          goalId: goalId,
          weekIndex: weekIndex,
          taskIndex: taskIndex,
          taskTitle: currentTask['task'], // Use major task title for assessment
          goalName: goal.title,
          category: goal.category,
        );
      } else {
        // If assessment task is being unticked, revert its completion and points
        final int pointsDeducted = currentTask['pointsAwarded'] ?? 0;
        if (pointsDeducted > 0) {
          gamificationProvider.removePoints(pointsDeducted);
        }
        currentTask['isCompleted'] = false;
        currentTask['wasCompleted'] = false;
        currentTask['highestAssessmentScore'] = 0.0;
        currentTask['pointsAwarded'] = 0;

        await docRef.update({'roadmap': roadmap});
        _recalculateProgress(goal, roadmap);
        notifyListeners();
      }
    } else {
      // For regular major tasks, toggle completion of its sub-tasks
      final subTasks = List<Map<String, dynamic>>.from(currentTask['subTasks'] ?? []);
      final subTask = subTasks[subTaskIndex]; // This is the actual sub-task being toggled
      final isSubTaskCurrentlyCompleted = subTask['isCompleted'] ?? false;

      subTask['isCompleted'] = !isSubTaskCurrentlyCompleted;
      if (subTask['isCompleted']) {
        subTask['wasCompleted'] = true; // Only set to true, never revert to false
        subTask['completedAt'] = Timestamp.now(); // Set completion timestamp
        gamificationProvider.updateStreak(); // Update streak on task completion
      } else {
        subTask['completedAt'] = null; // Clear completion timestamp if uncompleted
      }
      // If subTask['isCompleted'] becomes false, wasCompleted remains true if it was already true.
      currentTask['subTasks'] = subTasks; // Update the sub-tasks list in the parent task

      // Check if all sub-tasks are completed to update the parent major task's status
      final allSubTasksCompleted = subTasks.every((st) => st['isCompleted'] == true);
      currentTask['isCompleted'] = allSubTasksCompleted;
      if (allSubTasksCompleted) {
        currentTask['wasCompleted'] = true; // Only set to true, never revert to false
        currentTask['completedAt'] = Timestamp.now(); // Set completion timestamp for major task
        gamificationProvider.updateStreak(); // Update streak on major task completion
      } else {
        currentTask['completedAt'] = null; // Clear completion timestamp if uncompleted
      }
      // If currentTask['isCompleted'] becomes false, wasCompleted remains true if it was already true.

      try {
        await docRef.update({
          'roadmap': roadmap,
        });
        _recalculateProgress(goal, roadmap);
        notifyListeners();
      } catch (e) {
        // If the update fails, revert the change and show an error
        subTask['isCompleted'] = !subTask['isCompleted']; // Revert
        currentTask['isCompleted'] = !allSubTasksCompleted; // Revert parent task status
        _recalculateProgress(goal, roadmap);
        notifyListeners();
        showErrorDialog(
          context,
          'Error Toggling Sub-Task Completion',
          'There was an error toggling the sub-task completion. Please try again.',
        );
      }
    }
    _checkForRoadmapAdjustment(context, goal);
  }

  Future<void> toggleMajorTaskCompletion(
    BuildContext context,
    String goalId,
    int weekIndex,
    int taskIndex,
  ) async {
    final docRef = _firestore.collection('goals').doc(goalId);
    final doc = await docRef.get();
    if (!doc.exists) return;

    final goal = Goal.fromFirestore(doc);
    final roadmap = List<Map<String, dynamic>>.from(goal.roadmap);
    final tasks = List<Map<String, dynamic>>.from(
      roadmap[weekIndex]['tasks'],
    );
    final currentTask = tasks[taskIndex];
    final gamificationProvider = Provider.of<GamificationProvider>(context, listen: false);

    // Toggle the isCompleted status
    final isCurrentlyCompleted = currentTask['isCompleted'] ?? false;
    currentTask['isCompleted'] = !isCurrentlyCompleted;

    // If it's being completed, set wasCompleted to true and set completedAt
    if (currentTask['isCompleted']) {
      currentTask['wasCompleted'] = true;
      currentTask['completedAt'] = Timestamp.now(); // Set completion timestamp
      gamificationProvider.updateStreak(); // Update streak on task completion
    } else {
      // If it's being unticked, wasCompleted remains true if it was already true, but clear completedAt
      currentTask['completedAt'] = null;
    }
    // If it's being unticked, wasCompleted remains true if it was already true.

    try {
      await docRef.update({
        'roadmap': roadmap,
      });
      _recalculateProgress(goal, roadmap);
      notifyListeners();
    } catch (e) {
      // If the update fails, revert the change and show an error
      currentTask['isCompleted'] = isCurrentlyCompleted; // Revert
      _recalculateProgress(goal, roadmap);
      notifyListeners();
      showErrorDialog(
        context,
        'Error Toggling Task Completion',
        'There was an error toggling the task completion. Please try again.',
      );
    }
    _checkForRoadmapAdjustment(context, goal);
  }

  void _recalculateProgress(Goal goal, List<Map<String, dynamic>> roadmap) {
    int totalMajorTasks = 0;
    int completedMajorTasks = 0;

    for (var week in roadmap) {
      for (var task in week['tasks']) {
        totalMajorTasks++;
        // A major task is considered completed if it's an assessment task and passed,
        // OR if it's a regular task and all its sub-tasks are completed.
        if (task['isAssessment'] ?? false) {
          if ((task['isCompleted'] ?? false) && (task['highestAssessmentScore'] ?? 0.0) >= 0.6) {
            completedMajorTasks++;
          }
        } else {
          final subTasks = task['subTasks'] as List?;
          if (subTasks != null && subTasks.isNotEmpty) {
            if (subTasks.every((st) => st['isCompleted'] == true)) {
              completedMajorTasks++;
            }
          } else if (task['isCompleted'] ?? false) {
            // Fallback for tasks without sub-tasks, if they have an isCompleted flag
            completedMajorTasks++;
          }
        }
      }
    }

    goal.progress = totalMajorTasks > 0 ? completedMajorTasks / totalMajorTasks : 0.0;

    // Persist the updated progress to Firestore
    _firestore.collection('goals').doc(goal.id).update({'progress': goal.progress});

    // Update isCompletedGoal and status fields
    if (goal.progress >= 1.0 && !goal.isCompletedGoal) {
      _firestore.collection('goals').doc(goal.id).update({'isCompletedGoal': true, 'status': 'completed'});
    } else if (goal.progress < 1.0 && goal.isCompletedGoal) {
      _firestore.collection('goals').doc(goal.id).update({'isCompletedGoal': false, 'status': 'active'});
    }
  }

  // Helper method to determine if a major task is effectively completed for unlocking purposes
  bool _isMajorTaskEffectivelyCompleted(Map<String, dynamic> task) {
    // A major task is considered "effectively completed" if it was completed at any point.
    return task['wasCompleted'] ?? false;
  }

  // New method to check if a task is unlocked
  bool isTaskUnlocked(Goal goal, int weekIndex, int taskIndex) {
    final roadmap = List<Map<String, dynamic>>.from(goal.roadmap);

    // First task is always unlocked
    if (weekIndex == 0 && taskIndex == 0) {
      return true;
    }

    // Find the previous major task
    int previousWeekIndex = weekIndex;
    int previousTaskIndex = taskIndex - 1;

    if (previousTaskIndex < 0) {
      previousWeekIndex--;
      if (previousWeekIndex < 0) {
        // This case should ideally not be reached if the first task is handled
        return false;
      }
      final previousWeekTasks = List<Map<String, dynamic>>.from(roadmap[previousWeekIndex]['tasks']);
      previousTaskIndex = previousWeekTasks.length - 1;
    }

    final previousTask = List<Map<String, dynamic>>.from(roadmap[previousWeekIndex]['tasks'])[previousTaskIndex];

    // The current task is unlocked if the previous major task is effectively completed
    return _isMajorTaskEffectivelyCompleted(previousTask);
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

  Stream<List<Goal>> fetchAllGoalsForHistory(BuildContext context) {
    final user = _auth.currentUser;
    if (user == null) {
      return Stream.value([]);
    }

    return _firestore
        .collection('goals')
        .where('userId', isEqualTo: user.uid)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => Goal.fromFirestore(doc))
          .where((goal) => goal.isCompletedGoal || goal.isDeleted) // History shows completed or explicitly deleted goals
          .toList();
    });
  }

  Stream<Goal> getGoalStream(String goalId) {
    return _firestore.collection('goals').doc(goalId).snapshots().map((doc) {
      if (doc.exists) {
        return Goal.fromFirestore(doc);
      } else {
        throw Exception('Goal not found');
      }
    });
  }
}
