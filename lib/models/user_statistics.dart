/// Represents the data structure for a user's statistics document in Firestore.
class UserStatistics {
  // --- Goal Statistics ---
  final int totalGoals;
  final int goalsCompleted;
  final int goalsNotCompleted;
  final int activeGoals;

  // --- Module Statistics ---
  final int totalModules;
  final int modulesCompleted;
  final int modulesNotCompleted;

  // --- Task Statistics ---
  final int totalTasks;
  final int tasksCompleted;
  final int tasksNotCompleted;

  // --- Performance Metrics ---
  final double consistencyScore;
  final int currentStreak;
  final int highestStreak;

  // --- Category-specific completed goals ---
  final int completedStudyGoals;
  final int completedCareerGoals;
  final int completedFitnessGoals;

  /// Default constructor to create an instance of UserStatistics.
  /// It provides default values for all fields, ensuring no null values.
  UserStatistics({
    this.totalGoals = 0,
    this.goalsCompleted = 0,
    this.goalsNotCompleted = 0,
    this.activeGoals = 0,
    this.totalModules = 0,
    this.modulesCompleted = 0,
    this.modulesNotCompleted = 0,
    this.totalTasks = 0,
    this.tasksCompleted = 0,
    this.tasksNotCompleted = 0,
    this.consistencyScore = 0.0,
    this.currentStreak = 0,
    this.highestStreak = 0,
    this.completedStudyGoals = 0,
    this.completedCareerGoals = 0,
    this.completedFitnessGoals = 0,
  });

  /// A factory constructor that creates a UserStatistics instance
  /// from a Firestore document map (`Map<String, dynamic>`).
  /// This is the primary way data from Firestore is converted into a usable Dart object.
  factory UserStatistics.fromMap(Map<String, dynamic>? data) {
    // If the data from Firestore is null (e.g., the document doesn't exist),
    // return a default, empty UserStatistics object.
    if (data == null) {
      return UserStatistics();
    }

    // Safely extract data from the map, providing a default value (e.g., 0)
    // for each field in case it's missing from the document. This prevents null errors.
    return UserStatistics(
      totalGoals: data['totalGoals'] ?? 0,
      goalsCompleted: data['goalsCompleted'] ?? 0,
      goalsNotCompleted: data['goalsNotCompleted'] ?? 0,
      activeGoals: data['activeGoals'] ?? 0,
      totalModules: data['totalModules'] ?? 0,
      modulesCompleted: data['modulesCompleted'] ?? 0,
      modulesNotCompleted: data['modulesNotCompleted'] ?? 0,
      totalTasks: data['totalTasks'] ?? 0,
      tasksCompleted: data['tasksCompleted'] ?? 0,
      tasksNotCompleted: data['tasksNotCompleted'] ?? 0,
      // Ensure the score is treated as a double.
      consistencyScore: (data['consistencyScore'] ?? 0.0).toDouble(),
      currentStreak: data['currentStreak'] ?? 0,
      highestStreak: data['highestStreak'] ?? 0,
      completedStudyGoals: data['completedStudyGoals'] ?? 0,
      completedCareerGoals: data['completedCareerGoals'] ?? 0,
      completedFitnessGoals: data['completedFitnessGoals'] ?? 0,
    );
  }
}
