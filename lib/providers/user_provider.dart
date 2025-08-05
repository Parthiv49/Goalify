import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:goalify/models/premium_plan.dart';
import 'package:goalify/services/firebase_service.dart';

/// A provider that manages the state for the currently logged-in user.
class UserProvider extends ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();

  // --- Private backing fields for state ---
  String? _userName;
  String? _userEmail;
  String? _photoURL;
  String? _userId;
  bool _isPremium = false;
  bool _isNightMode = false;
  bool _areNotificationsEnabled = true;
  List<Map<String, dynamic>> _activeGoals = [];
  bool _isLoadingGoals = false;

  // --- Stream Subscriptions for real-time data ---
  StreamSubscription? _userProfileSubscription;
  StreamSubscription? _activeGoalsSubscription;

  // --- Public getters for UI access ---
  String? get userName => _userName;
  String? get userEmail => _userEmail;
  String? get photoURL => _photoURL;
  String? get userId => _userId;
  bool get isPremium => _isPremium;
  bool get isNightMode => _isNightMode;
  bool get areNotificationsEnabled => _areNotificationsEnabled;
  List<Map<String, dynamic>> get activeGoals => _activeGoals;
  bool get isLoadingGoals => _isLoadingGoals;

  /// Constructor: Sets up a listener for authentication state changes.
  UserProvider() {
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        _initializeUser(user);
      } else {
        _clearUserData();
      }
    });
  }

  /// Initializes all data streams for a logged-in user.
  void _initializeUser(User user) {
    _userId = user.uid;
    _userProfileSubscription?.cancel();

    _userProfileSubscription = _firebaseService.getUserProfile().listen((docSnapshot) {
      if (docSnapshot.exists) {
        final data = docSnapshot.data() as Map<String, dynamic>;
        _userName = data['displayName'] ?? user.displayName;
        _userEmail = data['email'] ?? user.email;
        _photoURL = data['photoURL'] ?? user.photoURL;
        _isPremium = data['isPremium'] ?? false;
        _isNightMode = data['nightModeEnabled'] ?? false;
        _areNotificationsEnabled = data['notificationsEnabled'] ?? true;
      } else {
        // Fallback to auth data if Firestore doc doesn't exist
        _userName = user.displayName;
        _userEmail = user.email;
        _photoURL = user.photoURL;
        _isPremium = false;
        _isNightMode = false;
        _areNotificationsEnabled = true;
      }
      notifyListeners();
    });
  }

  /// Fetches the user's active goals and listens for real-time updates.
  void fetchActiveGoals() {
    if (_isLoadingGoals) return; // Prevent multiple fetches
    _isLoadingGoals = true;
    notifyListeners();

    _activeGoalsSubscription?.cancel();
    _activeGoalsSubscription = _firebaseService.getActiveGoals().listen((goals) {
      goals.sort((a, b) => (b['isPinned'] as bool) ? 1 : -1);
      _activeGoals = goals;
      _isLoadingGoals = false;
      notifyListeners();
    });
  }

  /// Delegates toggling goal pin status to the service.
  Future<void> toggleGoalPinStatus(String goalId, bool currentStatus) async {
    // The UI updates via the stream, so no notifyListeners() is needed here.
    await _firebaseService.toggleGoalPinStatus(goalId, currentStatus);
  }

  /// Delegates settings updates to the service.
  Future<void> updateSettings(Map<String, dynamic> settings) async {
    await _firebaseService.updateUserSettings(settings);
  }

  /// Upgrades the user to premium and instantly updates the UI.
  Future<void> upgradeToPremium(PremiumPlan plan) async {
    await _firebaseService.upgradeToPremium(plan);
    _isPremium = true;
    notifyListeners();
  }

  /// Triggers the cancellation of the user's premium subscription.
  Future<void> cancelSubscription() async {
    await _firebaseService.cancelPremiumSubscription();
    _isPremium = false;
    notifyListeners();
  }

  /// Clears all user data and cancels streams on logout.
  void _clearUserData() {
    _userProfileSubscription?.cancel();
    _activeGoalsSubscription?.cancel();
    _userName = null;
    _userEmail = null;
    _photoURL = null;
    _userId = null;
    _isPremium = false;
    _isNightMode = false;
    _areNotificationsEnabled = true;
    _activeGoals = [];
    _isLoadingGoals = false;
    notifyListeners();
  }

  /// Cleans up resources when the provider is removed from the widget tree.
  @override
  void dispose() {
    _userProfileSubscription?.cancel();
    _activeGoalsSubscription?.cancel();
    super.dispose();
  }
}
