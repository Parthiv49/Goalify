import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:goalify/providers/goal_provider.dart';
import 'package:goalify/models/goal.dart';
import 'package:goalify/screens/goal_detail_screen.dart';
import 'package:intl/intl.dart'; // For date formatting

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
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
    final goalProvider = Provider.of<GoalProvider>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text("History", style: TextStyle(color: Colors.white)),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.grey,
          tabs: const [
            Tab(text: "Completed Goals"),
            Tab(text: "Deleted Goals"),
          ],
        ),
      ),
      body: StreamBuilder<List<Goal>>(
        stream: goalProvider.fetchAllGoalsForHistory(context),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return TabBarView(
              controller: _tabController,
              children: const [
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle_outline, size: 80, color: Colors.grey),
                      SizedBox(height: 20),
                      Text("No Completed Goals Yet", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                      SizedBox(height: 10),
                      Text("Goals you complete will appear here.", style: TextStyle(fontSize: 16, color: Colors.grey), textAlign: TextAlign.center),
                    ],
                  ),
                ),
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.delete_outline, size: 80, color: Colors.grey),
                      SizedBox(height: 20),
                      Text("No Deleted Goals Yet", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                      SizedBox(height: 10),
                      Text("Goals you delete will appear here.", style: TextStyle(fontSize: 16, color: Colors.grey), textAlign: TextAlign.center),
                    ],
                  ),
                ),
              ],
            );
          }

          final allGoals = snapshot.data!;
          
          final completedGoals = allGoals.where((goal) => goal.isCompletedGoal && !goal.isDeleted).toList();
          final deletedGoals = allGoals.where((goal) => goal.isDeleted).toList();

          return TabBarView(
            controller: _tabController,
            children: [
              // Completed Goals Tab
              completedGoals.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_circle_outline, size: 80, color: Colors.grey),
                          SizedBox(height: 20),
                          Text("No Completed Goals Yet", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                          SizedBox(height: 10),
                          Text("Goals you complete will appear here.", style: TextStyle(fontSize: 16, color: Colors.grey), textAlign: TextAlign.center),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16.0),
                      itemCount: completedGoals.length,
                      itemBuilder: (context, index) {
                        final goal = completedGoals[index];
                        return Card(
                          elevation: 2,
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          child: ListTile(
                            leading: Icon(_getIconForCategory(goal.category), color: Colors.green),
                            title: Text(goal.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text("Completed on: ${DateFormat('MMM dd, yyyy').format(goal.endDate)}"),
                            trailing: const Icon(Icons.check_circle, color: Colors.green),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => GoalDetailScreen(goalId: goal.id),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
              // Deleted Goals Tab
              deletedGoals.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.delete_outline, size: 80, color: Colors.grey),
                          SizedBox(height: 20),
                          Text("No Deleted Goals Yet", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                          SizedBox(height: 10),
                          Text("Goals you delete will appear here.", style: TextStyle(fontSize: 16, color: Colors.grey), textAlign: TextAlign.center),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16.0),
                      itemCount: deletedGoals.length,
                      itemBuilder: (context, index) {
                        final goal = deletedGoals[index];
                        return Dismissible(
                          key: Key(goal.id),
                          direction: DismissDirection.endToStart,
                          onDismissed: (direction) {
                            if (direction == DismissDirection.endToStart) {
                              goalProvider.unmarkGoalAsDeleted(context, goal.id);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text("${goal.title} restored!"),
                                  action: SnackBarAction(
                                    label: "Undo",
                                    onPressed: () {
                                      goalProvider.markGoalAsDeleted(context, goal.id);
                                    },
                                  ),
                                ),
                              );
                            }
                          },
                          background: Container(
                            color: Colors.green,
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: const Icon(Icons.restore, color: Colors.white),
                          ),
                          child: Card(
                            elevation: 2,
                            margin: const EdgeInsets.symmetric(vertical: 6),
                            child: ListTile(
                              leading: Icon(_getIconForCategory(goal.category), color: Colors.red),
                              title: Text(goal.title, style: const TextStyle(fontWeight: FontWeight.bold, decoration: TextDecoration.lineThrough)),
                              subtitle: Text("Deleted: ${DateFormat('MMM dd, yyyy').format(goal.createdAt.toDate())}"),
                              trailing: const Icon(Icons.delete_forever, color: Colors.red),
                              onTap: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text("Swipe left to restore ${goal.title}")));
                              },
                            ),
                          ),
                        );
                      },
                    ),
            ],
          );
        },
      ),
    );
  }
}
