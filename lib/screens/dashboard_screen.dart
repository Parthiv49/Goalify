import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:goalify/providers/user_provider.dart';
import 'package:goalify/screens/add_goal_screen.dart';
import 'package:goalify/screens/upgradeBottomSheet.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<UserProvider>(context, listen: false).fetchActiveGoals();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Get the provider once at the top of the build method.
    final userProvider = Provider.of<UserProvider>(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.emoji_events_outlined, size: 30, color: Colors.amberAccent),
            SizedBox(width: 8),
            Text("Goalify", style: TextStyle(fontSize: 20, color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          // **CONDITION**: Only show this button if the user is NOT premium.
          if (!userProvider.isPremium)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: InkWell(
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.black,
                    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                    builder: (context) => const UpgradeFullSheet(),
                  );
                },
                child: Chip(
                  backgroundColor: Colors.amberAccent,
                  label: const Text("Get Premium", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
                ),
              ),
            ),
        ],
      ),
      body: Consumer<UserProvider>(
        builder: (context, provider, child) {
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Welcome back, ${provider.userName ?? 'User'}!", style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),
                _buildGoalsContent(provider),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        shape: const CircleBorder(),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const AddGoalScreen()));
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildGoalsContent(UserProvider provider) {
    if (provider.isLoadingGoals) {
      return const Expanded(child: Center(child: CircularProgressIndicator()));
    }
    if (provider.activeGoals.isEmpty) {
      return const Expanded(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.flag_outlined, size: 80, color: Colors.grey),
              SizedBox(height: 20),
              Text("No Active Goals", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              SizedBox(height: 10),
              Text("Tap the '+' button to add your first goal!", style: TextStyle(fontSize: 16, color: Colors.grey), textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }
    return Expanded(
      child: ListView.builder(
        itemCount: provider.activeGoals.length,
        itemBuilder: (context, index) {
          final goal = provider.activeGoals[index];
          final isPinned = goal['isPinned'] ?? false;
          final endDate = (goal['endDate'] as Timestamp).toDate();
          return Card(
            elevation: 4,
            margin: const EdgeInsets.symmetric(vertical: 8),
            child: ListTile(
              leading: const Icon(Icons.track_changes, color: Colors.deepPurple),
              title: Text(goal['goalName'], style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text("Category: ${goal['category']}\nEnds on: ${DateFormat.yMMMd().format(endDate)}"),
              isThreeLine: true,
              trailing: IconButton(
                icon: Icon(isPinned ? Icons.push_pin : Icons.push_pin_outlined, color: isPinned ? Colors.deepPurple : Colors.grey),
                onPressed: () => provider.toggleGoalPinStatus(goal['id'], isPinned),
              ),
            ),
          );
        },
      ),
    );
  }
}