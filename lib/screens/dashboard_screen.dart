import 'package:flutter/material.dart';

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
    return Scaffold(
      appBar: AppBar(
        // leading: Icon(Icons.abc, size: 30),
        title: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: [
              Icon(Icons.abc, size: 30),
              SizedBox(width: 8),
              Text("Goalify"),
            ],
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: InkWell(
              onTap: () {
                // Navigate to Payroll
                showDialog(
                  context: context,
                  builder: (context) {
                    return AlertDialog(title: Text("Navigate to Payroll"));
                  },
                );
              },
              child: Text("Get Premium"),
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
            children: [statisticsBlock(), pinnedGoalBlock(), goalListBlock()],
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
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        onTap: (value) {
          if (value == 0) {
            // Statistics
          } else if (value == 1) {
            // Dashboard
          } else if (value == 2) {
            // Profile
          }
        },
        currentIndex: 1,
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: "Statistics",
          ),
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Dashboard"),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profile"),
        ],
      ),
    );
  }
}
