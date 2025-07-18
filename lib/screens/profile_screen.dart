import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:goalify/providers/user_provider.dart';
import 'package:goalify/screens/login_screen.dart';
import 'package:goalify/screens/settings_screen.dart';
import 'package:goalify/screens/upgradeBottomSheet.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:provider/provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  var editProfileFormKey = GlobalKey<FormState>();
  TextEditingController _displayNameController = TextEditingController();

  var db = FirebaseFirestore.instance;

  void UpdateData() {
    Map<String, dynamic> data = {'displayName': _displayNameController.text};

    db
        .collection('users')
        .doc(Provider.of<UserProvider>(context, listen: false).userId)
        .update(data);

    Provider.of<UserProvider>(context, listen: false).getData();
    _displayNameController.clear();
    Navigator.pop(context);
  }

  Widget editProfileSheet() {
    return Column(
      children: [
        const Text(
          "Edit Profile",
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 20),
        Form(
          key: editProfileFormKey,
          child: Column(
            children: [
              TextFormField(
                controller: _displayNameController,
                decoration: InputDecoration(
                  icon: Icon(Icons.person),
                  labelText: "Display Name",
                  hintText: Provider.of<UserProvider>(
                    context,
                    listen: false,
                  ).userName,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return "Please enter your display name";
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        SizedBox(height: 20),
        ElevatedButton(
          onPressed: () {
            if (editProfileFormKey.currentState!.validate()) {
              UpdateData();
            }
          },
          child: const Text("Save Changes"),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    var userProvider = Provider.of<UserProvider>(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text("Profile", style: TextStyle(color: Colors.white)),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          TextButton(
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.black,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                builder: (context) => const UpgradeFullSheet(),
              );
            },
            child: const Text(
              "Upgrade",
              style: TextStyle(
                color: Colors.amberAccent,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Profile Image & Info
              Center(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 50,
                      backgroundColor: Colors.white24,
                      backgroundImage: NetworkImage(userProvider.userPhotoUrl),
                    ),
                    const SizedBox(height: 20),
                    InkWell(
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.black),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          userProvider.userName,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.black,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      onTap: () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.white,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(20),
                            ),
                          ),
                          builder: (context) {
                            return Padding(
                              padding: MediaQuery.of(context).viewInsets,
                              child: Container(
                                height: 250,
                                padding: EdgeInsets.all(20),
                                child: editProfileSheet(),
                              ),
                            );
                          },
                        );
                      },
                    ),
                    Text(
                      userProvider.userEmail,
                      style: const TextStyle(color: Colors.black),
                    ),
                    const Text(
                      "Free / Premium",
                      style: TextStyle(color: Colors.black),
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),

              // My Goals box
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.black),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  "My Goals",
                  style: TextStyle(color: Colors.black, fontSize: 16),
                ),
              ),
              const SizedBox(height: 30),

              // Menu Items
              _menuItem(context, "Completed Goals"),
              _menuItem(context, "Active Goals"),
              _menuItem(context, "About"),
              _menuItem(context, "Customer Support"),
              _menuItem(context, "Settings"),
              const SizedBox(height: 20),

              // Logout
              GestureDetector(
                onTap: () async {
                  await FirebaseAuth.instance.signOut();
                  await GoogleSignIn().disconnect();
                  await GoogleSignIn().signOut();

                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LoginScreen(),
                    ),
                    (route) => false,
                  );
                },
                child: const Text(
                  "Log Out",
                  style: TextStyle(
                    color: Colors.redAccent,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuItem(BuildContext context, String title) {
    return GestureDetector(
      onTap: () {
        if (title == "Settings") {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const SettingsScreen()),
          );
        } else {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text("$title tapped")));
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Text(
          title,
          style: const TextStyle(color: Colors.black, fontSize: 16),
        ),
      ),
    );
  }
}
