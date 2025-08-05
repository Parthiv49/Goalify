import 'package:flutter/material.dart';
import 'package:goalify/providers/user_provider.dart';
import 'package:goalify/screens/edit_profile_screen.dart';
import 'package:provider/provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  // Method to show a confirmation dialog before cancelling the subscription
  void _showCancelConfirmationDialog(BuildContext context, UserProvider provider) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text("Cancel Subscription"),
          content: const Text("Are you sure you want to cancel your Premium subscription? This action cannot be undone."),
          actions: <Widget>[
            TextButton(
              child: const Text("Nevermind"),
              onPressed: () {
                Navigator.of(dialogContext).pop(); // Close the dialog
              },
            ),
            TextButton(
              child: const Text("Confirm", style: TextStyle(color: Colors.red)),
              onPressed: () {
                provider.cancelSubscription(); // Call the provider method
                Navigator.of(dialogContext).pop(); // Close the dialog
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Settings"),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: Consumer<UserProvider>(
        builder: (context, userProvider, child) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8.0),
                child: Text("Account", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.deepPurple)),
              ),
              Card(
                elevation: 2,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.edit_note),
                      title: const Text("Edit Profile"),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        Navigator.push(context, MaterialPageRoute(builder: (context) => const EditProfileScreen()));
                      },
                    ),
                    // **CONDITION**: Only show this if the user IS premium.
                    if (userProvider.isPremium) ...[
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        leading: Icon(Icons.credit_card_off, color: Colors.redAccent.shade100),
                        title: const Text("Cancel Subscription"),
                        onTap: () {
                          _showCancelConfirmationDialog(context, userProvider);
                        },
                      ),
                    ]
                  ],
                ),
              ),
              const Divider(height: 30),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8.0),
                child: Text("App Settings", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.deepPurple)),
              ),
              Card(
                elevation: 2,
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text("Night Mode"),
                      value: userProvider.isNightMode,
                      onChanged: (newValue) => userProvider.updateSettings({'nightModeEnabled': newValue}),
                      secondary: const Icon(Icons.dark_mode_outlined),
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    SwitchListTile(
                      title: const Text("Notifications"),
                      value: userProvider.areNotificationsEnabled,
                      onChanged: (newValue) => userProvider.updateSettings({'notificationsEnabled': newValue}),
                      secondary: const Icon(Icons.notifications_active_outlined),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
