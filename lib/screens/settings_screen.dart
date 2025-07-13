import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isNightMode = false;
  bool _isNotificationsEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isNightMode = prefs.getBool('night_mode') ?? false;
      _isNotificationsEnabled = prefs.getBool('notifications') ?? true;
    });
  }

  Future<void> _updateNightMode(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('night_mode', value);
    setState(() {
      _isNightMode = value;
    });
  }

  Future<void> _updateNotifications(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notifications', value);
    setState(() {
      _isNotificationsEnabled = value;
    });
  }

  void _onEditPressed() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Edit Profile tapped")),
    );
    // TODO: Navigate to Edit Profile screen
    // Navigator.push(context, MaterialPageRoute(builder: (_) => EditProfileScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Settings"),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: GestureDetector(
              onTap: _onEditPressed,
              child: const Text(
                "Edit Profile",
                style: TextStyle(
                  color: Colors.deepPurple,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
          const SizedBox(height: 30),

          SwitchListTile(
            title: const Text("Night Mode"),
            value: _isNightMode,
            onChanged: _updateNightMode,
            secondary: const Icon(Icons.dark_mode),
          ),
          const Divider(),

          SwitchListTile(
            title: const Text("Notifications"),
            value: _isNotificationsEnabled,
            onChanged: _updateNotifications,
            secondary: const Icon(Icons.notifications_active),
          ),
        ],
      ),
    );
  }
}
