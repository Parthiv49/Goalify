import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:goalify/models/premium_plan.dart';
import 'package:goalify/models/user_gamification_stats.dart';
import 'package:goalify/models/user_statistics.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// A service class that handles all Firebase interactions for the app.
class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // --- Getters ---
  String? get userUid => _auth.currentUser?.uid;

  // --- Authentication Methods ---

  Future<User?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) return null; // User cancelled

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential = await _auth.signInWithCredential(
        credential,
      );
      final User? user = userCredential.user;

      if (user != null) {
        await saveUserToFirestore(user);
        await _initializeGamificationStats(user.uid);
        return user;
      }
    } catch (e) {
      print("Error during Google Sign-In: $e");
      rethrow;
    }
    return null;
  }

  Future<void> logout() async {
    await GoogleSignIn().signOut();
    await _auth.signOut();
  }

  // --- User Data Methods ---

  Future<void> saveUserToFirestore(User user) async {
    final userDocRef = _firestore.collection('users').doc(user.uid);
    final userDoc = await userDocRef.get();

    if (!userDoc.exists) {
      await userDocRef.set({
        'uid': user.uid,
        'email': user.email,
        'displayName': user.displayName,
        'isPremium': false,
        'nightModeEnabled': false,
        'notificationsEnabled': true,
        'premiumStartDate': null,
        'premiumEndDate': null,
      });
    }
  }

  Future<void> _initializeGamificationStats(String userId) async {
    final statsDocRef = _firestore.collection('gamification').doc(userId);
    final statsDoc = await statsDocRef.get();

    if (!statsDoc.exists) {
      final initialStats = UserGamificationStats(
        userId: userId,
        lastActivityDate: DateTime.now(),
      );
      await statsDocRef.set(initialStats.toMap());
    }
  }

  Stream<DocumentSnapshot> getUserProfile() {
    if (userUid == null) return const Stream.empty();
    return _firestore.collection('users').doc(userUid).snapshots();
  }

  Future<void> updateUserProfile({
    required String displayName,
    File? photoFile,
  }) async {
    if (userUid == null) return;
    final user = _auth.currentUser;
    if (user == null) return;

    final userDocRef = _firestore.collection('users').doc(userUid);
    final updateData = {'displayName': displayName};

    if (photoFile != null) {
      final ref = _storage.ref().child('user_photos').child('$userUid.jpg');
      await ref.putFile(photoFile);
      final newPhotoURL = await ref.getDownloadURL();
      updateData['photoURL'] = newPhotoURL;
      await user.updatePhotoURL(newPhotoURL);
    }

    if (user.displayName != displayName) {
      await user.updateDisplayName(displayName);
    }

    await userDocRef.update(updateData);
  }

  Future<void> updateUserSettings(Map<String, dynamic> settings) async {
    if (userUid == null) return;
    await _firestore.collection('users').doc(userUid).update(settings);
  }

  // --- Goal Management Methods ---

  Future<void> addGoal({
    required String goalName,
    required int duration,
    required String category,
    required String roadmap,
    required String difficulty,
  }) async {
    if (userUid == null) return;
    final startDate = DateTime.now();
    final endDate = startDate.add(Duration(days: duration));
    await _firestore.collection('goals').add({
      'userId': userUid,
      'goalName': goalName,
      'duration': duration,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'category': category,
      'roadmap': roadmap,
      'currentProgress': 0.0,
      'status': 'active', // Important for stats calculation
      'isPinned': false,
      'difficulty': difficulty,
    });
  }

  Stream<List<Map<String, dynamic>>> getActiveGoals() {
    if (userUid == null) return Stream.value([]);
    return _firestore
        .collection('goals')
        .where('userId', isEqualTo: userUid)
        .where('status', isEqualTo: 'active')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
            final data = doc.data();
            data['id'] = doc.id;
            return data;
          }).toList(),
        );
  }

  Future<void> toggleGoalPinStatus(String goalId, bool currentStatus) async {
    await _firestore.collection('goals').doc(goalId).update({
      'isPinned': !currentStatus,
    });
  }

  // --- Statistics and Premium Methods ---

  Stream<UserStatistics> getUserStatistics() {
    if (userUid == null) {
      return Stream.value(UserStatistics());
    }

    return _firestore
        .collection('goals')
        .where('userId', isEqualTo: userUid)
        .snapshots()
        .map((querySnapshot) {
      final goals = querySnapshot.docs;
      int totalGoals = goals.length;
      int activeGoals = 0;
      int goalsCompleted = 0;
      int goalsNotCompleted = 0;
      int totalTasks = 0;
      int tasksCompleted = 0;
      Map<String, int> categoryDistribution = {};
      Set<DateTime> completionDates = {};

      for (var doc in goals) {
        final data = doc.data();
        final status = data['status'] as String?;
        final category = data['category'] as String? ?? 'Others';
        final roadmap = data['roadmap'] as List<dynamic>? ?? [];

        categoryDistribution[category] =
            (categoryDistribution[category] ?? 0) + 1;

        if (status == 'completed') {
          goalsCompleted++;
        } else if (status == 'active') {
          activeGoals++;
        } else {
          goalsNotCompleted++;
        }

        for (var week in roadmap) {
          final tasks = week['tasks'] as List<dynamic>? ?? [];
          totalTasks += tasks.length;
          for (var task in tasks) {
            if (task['isCompleted'] == true) {
              tasksCompleted++;
              if (task['completedAt'] != null) {
                completionDates.add((task['completedAt'] as Timestamp).toDate());
              }
            }
          }
        }
      }

      int currentStreak = 0;
      if (completionDates.isNotEmpty) {
        List<DateTime> sortedDates = completionDates.toList()..sort((a, b) => b.compareTo(a));
        DateTime today = DateTime.now();
        DateTime currentDate = DateTime(today.year, today.month, today.day);

        for (int i = 0; i < sortedDates.length; i++) {
          DateTime completionDate = DateTime(sortedDates[i].year, sortedDates[i].month, sortedDates[i].day);
          if (completionDate == currentDate) {
            currentStreak++;
            currentDate = currentDate.subtract(const Duration(days: 1));
          } else {
            break;
          }
        }
      }

      double consistencyScore = 0;
      if (completionDates.isNotEmpty) {
        DateTime thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
        int daysWithCompletions = completionDates.where((date) => date.isAfter(thirtyDaysAgo)).toSet().length;
        consistencyScore = daysWithCompletions / 30.0;
      }

      return UserStatistics(
        totalGoals: totalGoals,
        activeGoals: activeGoals,
        goalsCompleted: goalsCompleted,
        goalsNotCompleted: goalsNotCompleted,
        totalTasks: totalTasks,
        tasksCompleted: tasksCompleted,
        currentStreak: currentStreak,
        consistencyScore: consistencyScore,
      );
    });
  }

  Stream<Map<DateTime, int>> getCompletionDates() {
    if (userUid == null) {
      return Stream.value({});
    }

    return _firestore
        .collection('goals')
        .where('userId', isEqualTo: userUid)
        .snapshots()
        .map((querySnapshot) {
      final Map<DateTime, int> completionDates = {};
      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        final roadmap = data['roadmap'] as List<dynamic>? ?? [];
        for (var week in roadmap) {
          final tasks = week['tasks'] as List<dynamic>? ?? [];
          for (var task in tasks) {
            if (task['isCompleted'] == true && task['completedAt'] != null) {
              final date = (task['completedAt'] as Timestamp).toDate();
              final day = DateTime(date.year, date.month, date.day);
              completionDates[day] = (completionDates[day] ?? 0) + 1;
            }
          }
        }
      }
      return completionDates;
    });
  }

  Future<void> upgradeToPremium(PremiumPlan plan) async {
    if (userUid == null) return;
    final startDate = DateTime.now();
    final endDate = startDate.add(Duration(days: plan.durationInDays));
    await _firestore.collection('users').doc(userUid).set({
      'isPremium': true,
      'premiumDuration': plan.durationInDays,
      'premiumStartDate': Timestamp.fromDate(startDate),
      'premiumEndDate': Timestamp.fromDate(endDate),
    }, SetOptions(merge: true));
  }

  Future<void> cancelPremiumSubscription() async {
    if (userUid == null) return;
    await _firestore.collection('users').doc(userUid).update({
      'isPremium': false,
      'premiumDuration': FieldValue.delete(),
      'premiumStartDate': FieldValue.delete(),
      'premiumEndDate': FieldValue.delete(),
    });
  }

  // --- Gamification Methods ---

  Stream<UserGamificationStats> getUserGamificationStats() {
    if (userUid == null) {
      return Stream.value(UserGamificationStats(
        userId: '',
        lastActivityDate: DateTime.now(),
      ));
    }
    return _firestore
        .collection('gamification')
        .doc(userUid)
        .snapshots()
        .map((snapshot) {
      if (snapshot.exists) {
        return UserGamificationStats.fromMap(
            snapshot.data() as Map<String, dynamic>);
      } else {
        // If stats don't exist, create them
        _initializeGamificationStats(userUid!);
        return UserGamificationStats(
          userId: userUid!,
          lastActivityDate: DateTime.now(),
        );
      }
    });
  }

  Future<void> updateUserGamificationStats(
      UserGamificationStats stats) async {
    if (userUid == null) return;
    await _firestore
        .collection('gamification')
        .doc(userUid)
        .update(stats.toMap());
  }
}
