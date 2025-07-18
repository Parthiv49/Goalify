import 'package:flutter/material.dart';
import 'package:goalify/providers/user_provider.dart';
import 'package:goalify/screens/upgradeBottomSheet.dart';
import 'package:provider/provider.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Widget statisticsBlock() {
    return Container(
      height: 100,
      width: 100,
      color: Colors.red[100],
      child: Text("Statistics"),
    );
  }

  Widget pinnedGoalBlock() {
    return Container(
      height: 100,
      width: 100,
      color: Colors.blueAccent[100],
      child: Text("Pinned Goal"),
    );
  }

  Widget goalListBlock() {
    return Container(
      height: 100,
      width: 100,
      color: Colors.greenAccent[100],
      child: Text("List of Goals"),
    );
  }

  @override
  Widget build(BuildContext context) {
    var userProvider = Provider.of<UserProvider>(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        title: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: const [
              Icon(
                Icons.emoji_events_outlined,
                size: 30,
                color: Colors.amberAccent,
              ),
              SizedBox(width: 8),
              Text(
                "Goalify",
                style: TextStyle(
                  fontSize: 20,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: InkWell(
              onTap: () {
                // Open full-screen bottom sheet for upgrade
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.black,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  builder: (context) => const UpgradeFullSheet(),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.amberAccent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  "Get Premium",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Container(
        height: double.infinity,
        width: double.infinity,
        color: Colors.white10,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              statisticsBlock(),
              pinnedGoalBlock(),
              goalListBlock(),
              Text(
                "Hello, ${userProvider.userName ?? 'User'}",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.all(8.0),
        child: FloatingActionButton(
          shape: CircleBorder(),
          onPressed: () {
            // Add Goals
            showDialog(
              context: context,
              builder: (context) {
                return AlertDialog(title: Text("Navigate to Add Goals"));
              },
            );
          },
          child: Icon(Icons.add),
        ),
      ),
    );
  }
}
