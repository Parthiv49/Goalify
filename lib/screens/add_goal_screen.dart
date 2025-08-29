import 'package:flutter/material.dart';
import 'package:goalify/models/goal_template.dart';
import 'package:goalify/providers/goal_provider.dart';
import 'package:goalify/screens/assessment_test_screen.dart';
import 'package:goalify/screens/goal_templates_screen.dart';
import 'package:goalify/services/ai_service.dart';
import 'package:provider/provider.dart';

class AddGoalScreen extends StatefulWidget {
  final GoalTemplate? template;

  const AddGoalScreen({super.key, this.template});

  @override
  State<AddGoalScreen> createState() => _AddGoalScreenState();
}

class _AddGoalScreenState extends State<AddGoalScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _goalNameController;
  late TextEditingController _durationController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _goalNameController =
        TextEditingController(text: widget.template?.title ?? '');
    _durationController =
        TextEditingController(text: widget.template?.duration ?? '');
  }

  /// Handles the logic for adding a new goal.
  Future<void> _handleAddNewGoal() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    // Client-side check for overly broad goals
    final goalTitle = _goalNameController.text.trim().toLowerCase();
    const broadGoals = ['learn a new skill', 'learn a language', 'get fit', 'read a book'];

    if (broadGoals.contains(goalTitle)) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Goal Too Broad'),
          content: const Text('Please specify a more detailed goal. For example, instead of "learn a language," try "learn Spanish."'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                setState(() => _isLoading = false);
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    final aiService = AIService();
    final category = await aiService.detectCategory(_goalNameController.text);
    final feasibility = await aiService.feasibilityCheck(
      _goalNameController.text,
      _durationController.text,
      category,
    );

    final String status = feasibility['status'] ?? 'feasible';
    final String reason = feasibility['reason'] ?? '';
    final String? suggestedDuration = feasibility['suggested_duration'];

    switch (status) {
      case 'unrealistic':
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Goal Unrealistic'),
            content: Text('$reason\n\nSuggested duration: $suggestedDuration days.'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  setState(() {
                    _durationController.text = suggestedDuration!;
                    _isLoading = false;
                  });
                  _proceedWithGoalCreation();
                },
                child: const Text('Adjust Duration'),
              ),
            ],
          ),
        );
        break;
      case 'unfeasible':
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Goal Unfeasible'),
            content: Text(reason),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  setState(() => _isLoading = false);
                },
                child: const Text('Go Back'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _proceedWithGoalCreation();
                },
                child: const Text('Proceed Anyway'),
              ),
            ],
          ),
        );
        break;
      case 'too_broad':
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Goal Too Broad'),
            content: Text(reason),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  setState(() => _isLoading = false);
                },
                child: const Text('OK'),
              ),
            ],
          ),
        );
        break;
      case 'feasible':
      default:
        _proceedWithGoalCreation();
        break;
    }
  }

  Future<void> _proceedWithGoalCreation() async {
    await Provider.of<GoalProvider>(context, listen: false).handleGoalCreation(
      context: context,
      title: _goalNameController.text,
      duration: _durationController.text,
    );

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    // Clean up the controllers when the widget is disposed.
    _goalNameController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Create a New Goal"),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "Let's get started on your next achievement.",
                style: TextStyle(fontSize: 18, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),

              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => GoalTemplatesScreen(),
                    ),
                  );
                },
                child: const Text('Choose from a Template'),
              ),

              const SizedBox(height: 20),

              // Goal Name Field
              TextFormField(
                controller: _goalNameController,
                decoration: const InputDecoration(
                  labelText: "Goal Name",
                  hintText: "e.g., Learn Flutter Development",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.flag_outlined),
                ),
                validator: (value) => value == null || value.isEmpty
                    ? 'Please enter a goal name'
                    : null,
              ),
              const SizedBox(height: 20),

              // Duration Field
              TextFormField(
                controller: _durationController,
                decoration: const InputDecoration(
                  labelText: "Duration (in days)",
                  hintText: "e.g., 30",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.timer_outlined),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a duration';
                  }
                  if (int.tryParse(value) == null) {
                    return 'Please enter a valid number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Show a loading indicator OR the 'Add Goal' button.
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton.icon(
                      icon: const Icon(Icons.add_task),
                      label: const Text("Add Goal"),
                      onPressed: _handleAddNewGoal,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
