import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:goalify/models/premium_plan.dart';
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
      userDocRef.set({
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
  }) async {
    if (userUid == null) return;
    final startDate = DateTime.now();
    final endDate = startDate.add(Duration(days: duration));
    await _firestore.collection('goals').add({
      'uid': userUid,
      'goalName': goalName,
      'duration': duration,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'category': category,
      'currentProgress': 0.0,
      'status': 'active', // Important for stats calculation
      'isPinned': false,
    });
  }

  Stream<List<Map<String, dynamic>>> getActiveGoals() {
    if (userUid == null) return Stream.value([]);
    return _firestore
        .collection('goals')
        .where('uid', isEqualTo: userUid)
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

  /// **UPDATED METHOD**: Fetches all user goals and calculates statistics on the client side.
  /// This replaces the need for a separate `userStatistics` collection.
  Stream<UserStatistics> getUserStatistics() {
    if (userUid == null) {
      return Stream.value(UserStatistics());
    }

    // Listen to the entire 'goals' collection for this user.
    return _firestore
        .collection('goals')
        .where('uid', isEqualTo: userUid)
        .snapshots()
        .map((querySnapshot) {
          // The '.map' operator transforms the stream of goals...
          final goals = querySnapshot.docs;

          // ...into a stream of calculated UserStatistics objects.
          int totalGoals = goals.length;
          int activeGoals = 0;
          int goalsCompleted = 0;
          int goalsNotCompleted = 0;

          // Loop through each goal document to calculate the stats.
          for (var doc in goals) {
            final status = doc.data()['status'] as String?;
            switch (status) {
              case 'active':
                activeGoals++;
                break;
              case 'completed':
                goalsCompleted++;
                break;
              default: // Includes 'archived', 'failed', or null status
                goalsNotCompleted++;
                break;
            }
          }

          // NOTE: For a complete app, you would also fetch and count tasks
          // from the `moduleTasks` sub-collections for each goal here.

          return UserStatistics(
            totalGoals: totalGoals,
            activeGoals: activeGoals,
            goalsCompleted: goalsCompleted,
            goalsNotCompleted: goalsNotCompleted,
            // Other stats like tasks and streaks would be calculated here too.
            // For now they will correctly default to 0.
          );
        });
  }

  Future<void> upgradeToPremium(PremiumPlan plan) async {
    if (userUid == null) return;
    final startDate = DateTime.now();
    final endDate = startDate.add(Duration(days: plan.durationInDays));
    await _firestore.collection('users').doc(userUid).update({
      'isPremium': true,
      'premiumDuration': plan.durationInDays,
      'premiumStartDate': Timestamp.fromDate(startDate),
      'premiumEndDate': Timestamp.fromDate(endDate),
    });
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
}
