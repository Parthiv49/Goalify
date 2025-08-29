import 'package:flutter/material.dart';
import 'package:goalify/providers/gamification_provider.dart';
import 'package:goalify/providers/user_provider.dart';
import 'package:goalify/screens/login_screen.dart';
import 'package:goalify/screens/achievements_screen.dart';
import 'package:goalify/screens/settings_screen.dart';
import 'package:goalify/screens/upgradeBottomSheet.dart';
import 'package:goalify/screens/history_screen.dart'; // Import the new HistoryScreen
import 'package:goalify/services/firebase_service.dart';
import 'package:provider/provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Helper method to handle logout, delegated to the service.
  Future<void> _handleLogout(BuildContext context) async {
    final firebaseService = FirebaseService();
    await firebaseService.logout();
    if (context.mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // We only need the provider for the conditional logic in the AppBar.
    final userProvider = Provider.of<UserProvider>(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text("Profile", style: TextStyle(color: Colors.white)),
        elevation: 0,
        actions: [
          // **CONDITION**: Only show this button if the user is NOT premium.
          if (!userProvider.isPremium)
            TextButton(
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.black,
                  shape: const RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(20))),
                  builder: (context) => const UpgradeFullSheet(),
                );
              },
              child: const Text("Upgrade",
                  style: TextStyle(
                      color: Colors.amberAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 14)),
            ),
          const SizedBox(width: 10),
        ],
      ),
      // Use a Consumer to rebuild the UI whenever user data from the provider changes.
      body: Consumer<UserProvider>(
        builder: (context, provider, child) {
          final photoURL = provider.photoURL;
          final isPremium = provider.isPremium;
          return Consumer<GamificationProvider>(
            builder: (context, gamificationProvider, child) {
              final stats = gamificationProvider.stats;
              return SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Center(
                  child: Column(
                    children: [
                      // --- Profile Header ---
                      CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.grey.shade300,
                    backgroundImage:
                        photoURL != null ? NetworkImage(photoURL) : null,
                    child: photoURL == null
                        ? const Icon(Icons.person,
                            size: 50, color: Colors.white)
                        : null,
                  ),
                  const SizedBox(height: 20),
                  Text(provider.userName ?? "Guest User",
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 5),
                  Text(provider.userEmail ?? "No email",
                      style:
                          const TextStyle(fontSize: 16, color: Colors.grey)),
                  const SizedBox(height: 10),
                  Chip(
                    label: Text(isPremium ? 'Premium Member' : 'Free Member'),
                    backgroundColor:
                        isPremium ? Colors.amberAccent : Colors.grey[200],
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  const SizedBox(height: 20),
                  // --- Gamification Stats ---
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _StatItem(
                        icon: Icons.star,
                        label: 'Points',
                        value: stats?.points.toString() ?? '0',
                      ),
                      _StatItem(
                        icon: Icons.whatshot,
                        label: 'Streak',
                        value: '${stats?.streak.toString() ?? '0'} days',
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),

                  // --- Restored Menu Items ---
                  _MenuItem(
                    title: "Settings",
                    icon: Icons.settings_outlined,
                    onTap: () {
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => const SettingsScreen()));
                    },
                  ),
                  _MenuItem(
                    title: "Achievements",
                    icon: Icons.emoji_events_outlined,
                    onTap: () {
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => AchievementsScreen()));
                    },
                  ),
                  _MenuItem(
                    title: "History",
                    icon: Icons.history,
                    onTap: () {
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => const HistoryScreen()));
                    },
                  ),
                  _MenuItem(
                    title: "Customer Support",
                    icon: Icons.support_agent_outlined,
                    onTap: () {
                      // TODO: Implement navigation or action for support.
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text("Navigate to Customer Support")));
                    },
                  ),
                  _MenuItem(
                    title: "About Goalify",
                    icon: Icons.info_outline,
                    onTap: () {
                      // TODO: Implement 'About' dialog or screen.
                      ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Show About Page")));
                    },
                  ),
                  const SizedBox(height: 20),

                  // --- Logout Button ---
                  ElevatedButton.icon(
                    icon: const Icon(Icons.logout, color: Colors.white),
                    label: const Text("Log Out",
                        style: TextStyle(color: Colors.white)),
                    onPressed: () => _handleLogout(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  ),
);
}
}

/// A reusable widget for creating consistent menu items.
class _MenuItem extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const _MenuItem({
    required this.title,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        leading: Icon(icon, color: Colors.deepPurple),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
        trailing:
            const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Colors.deepPurple, size: 30),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 14, color: Colors.grey),
        ),
      ],
    );
  }
}
