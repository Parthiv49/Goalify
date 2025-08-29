import 'package:flutter/material.dart';
import 'package:goalify/providers/goal_provider.dart';
import 'package:goalify/providers/user_provider.dart';
import 'package:goalify/screens/add_goal_screen.dart';
import 'package:goalify/screens/goal_detail_screen.dart';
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
    // Fetch initial data
    Provider.of<GoalProvider>(context, listen: false).fetchGoals(context);
    // Check for overdue goals after the first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkForOverdueGoals();
    });
  }

  void _checkForOverdueGoals() {
    final goalProvider = Provider.of<GoalProvider>(context, listen: false);
    final overdueGoals = goalProvider.goals.where((goal) => goal.endDate.isBefore(DateTime.now()) && goal.progress < 1.0).toList();
    if (overdueGoals.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('You have ${overdueGoals.length} overdue goal(s).'),
          action: SnackBarAction(
            label: 'View',
            onPressed: () {
              // Navigate to the first overdue goal
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => GoalDetailScreen(goalId: overdueGoals.first.id),
                ),
              );
            },
          ),
        ),
      );
    }
  }

  // Helper method to get an icon for a category
  IconData _getIconForCategory(String category) {
    switch (category) {
      case 'Work':
        return Icons.work;
      case 'Study':
        return Icons.school;
      case 'Health':
        return Icons.favorite;
      case 'Personal':
        return Icons.person;
      default:
        return Icons.more_horiz;
    }
  }

  @override
  Widget build(BuildContext context) {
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
      body: Consumer<GoalProvider>(
        builder: (context, goalProvider, child) {
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Welcome back, ${userProvider.userName ?? 'User'}!", style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Consumer<UserProvider>(
                  builder: (context, userProvider, child) {
                    if (userProvider.motivationalMessage == null) {
                      return const SizedBox.shrink();
                    }
                    return Text(
                      userProvider.motivationalMessage!,
                      style: const TextStyle(fontSize: 16, fontStyle: FontStyle.italic),
                    );
                  },
                ),
                const SizedBox(height: 20),
                _buildGoalsContent(goalProvider),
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

  Widget _buildGoalsContent(GoalProvider provider) {
    if (provider.isLoading) {
      return const Expanded(child: Center(child: CircularProgressIndicator()));
    }
    if (provider.goals.isEmpty) {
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
        itemCount: provider.goals.length,
        itemBuilder: (context, index) {
          final goal = provider.goals[index];
          final goalToDelete = goal;
          return Dismissible(
            key: Key(goal.id),
            direction: DismissDirection.endToStart,
            onDismissed: (direction) {
              provider.markGoalAsDeleted(context, goal.id);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("${goal.title} moved to trash"),
                  action: SnackBarAction(
                    label: "Undo",
                    onPressed: () {
                      provider.unmarkGoalAsDeleted(context, goalToDelete.id);
                    },
                  ),
                ),
              );
            },
            background: Container(
              color: Colors.red,
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: const Icon(Icons.delete, color: Colors.white),
            ),
            child: Card(
              elevation: 4,
              margin: const EdgeInsets.symmetric(vertical: 8),
              child: ListTile(
                leading: Icon(_getIconForCategory(goal.category), color: Colors.deepPurple),
                title: Text(goal.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text("Duration: ${goal.duration} days"),
                trailing: IconButton(
                  icon: Icon(goal.isPinned ? Icons.push_pin : Icons.push_pin_outlined, color: goal.isPinned ? Colors.deepPurple : Colors.grey),
                  onPressed: () => provider.togglePinStatus(context, goal.id),
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => GoalDetailScreen(goalId: goal.id),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
