import 'package:flutter/material.dart';
import 'package:goalify/models/goal.dart';
import 'package:goalify/providers/goal_provider.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class GoalDetailScreen extends StatelessWidget {
  final String goalId;

  const GoalDetailScreen({super.key, required this.goalId});

  @override
  Widget build(BuildContext context) {
    final goalProvider = Provider.of<GoalProvider>(context);
    final goal = goalProvider.goals.firstWhere((g) => g.id == goalId);

    return Scaffold(
      appBar: AppBar(
        title: Text(goal.title),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () => _showDifficultyDialog(context, goalProvider, goalId),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Category: ${goal.category}', style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 8),
            Text('Duration: ${goal.duration} days', style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 8),
            Text('Difficulty: ${goal.difficulty}', style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: goal.progress,
              backgroundColor: Colors.grey[300],
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.deepPurple),
            ),
            const SizedBox(height: 8),
            Text('${(goal.progress * 100).toStringAsFixed(0)}% Complete', style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 24),
            const Text('Roadmap', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Expanded(
              child: goalProvider.isGeneratingRoadmap
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      itemCount: goal.roadmap.length,
                      itemBuilder: (context, index) {
                  final step = goal.roadmap[index];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(step['title'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      ...((step['tasks'] as List).map((task) {
                        return CheckboxListTile(
                          title: Text(task['task']),
                          value: task['isCompleted'],
                          onChanged: (bool? value) {
                            goalProvider.toggleTaskCompletion(goalId, index, (step['tasks'] as List).indexOf(task));
                          },
                        );
                      }).toList()),
                      const SizedBox(height: 20),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDifficultyDialog(BuildContext context, GoalProvider goalProvider, String goalId) {
    int selectedDifficulty = goalProvider.goals.firstWhere((g) => g.id == goalId).difficulty;
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Adjust Difficulty'),
          content: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return SizedBox(
                height: 100,
                child: Slider(
                  value: selectedDifficulty.toDouble(),
                  min: 1,
                  max: 5,
                  divisions: 4,
                  label: selectedDifficulty.toString(),
                  onChanged: (double value) {
                    setState(() {
                      selectedDifficulty = value.toInt();
                    });
                  },
                ),
              );
            },
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('Save'),
              onPressed: () {
                goalProvider.adjustDifficulty(goalId, selectedDifficulty);
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }
}
