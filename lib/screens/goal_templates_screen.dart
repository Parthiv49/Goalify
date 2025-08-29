import 'package:flutter/material.dart';
import 'package:goalify/models/goal_template.dart';
import 'package:goalify/screens/add_goal_screen.dart';
import 'package:goalify/services/goal_templates_service.dart';

class GoalTemplatesScreen extends StatelessWidget {
  final GoalTemplatesService _goalTemplatesService = GoalTemplatesService();

  GoalTemplatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final templates = GoalTemplatesService.getGoalTemplates();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose a Template'),
      ),
      body: ListView.builder(
        itemCount: templates.length,
        itemBuilder: (context, index) {
          final template = templates[index];
          return ListTile(
            title: Text(template.title),
            subtitle: Text(template.description),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AddGoalScreen(template: template),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
