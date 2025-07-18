import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class UserProvider extends ChangeNotifier {
  String userName = "";
  String userEmail = "";
  String userPhotoUrl = "";
  String userId = FirebaseAuth.instance.currentUser?.uid ?? "";

  var db = FirebaseFirestore.instance;

  void getData() {
    var userId = FirebaseAuth.instance.currentUser!.uid;

    db.collection('users').doc(userId.toString()).get().then((doc) {
      if (doc.exists) {
        userName = doc['displayName'];
        userEmail = doc['email'];
        userPhotoUrl = doc['displayPicture'];
        notifyListeners();
      }
    });
  }
}
