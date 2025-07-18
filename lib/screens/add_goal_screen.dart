import 'package:flutter/material.dart';
import 'package:goalify/services/firebase_service.dart';

class AddGoalScreen extends StatefulWidget {
  const AddGoalScreen({super.key});

  @override
  State<AddGoalScreen> createState() => _AddGoalScreenState();
}

class _AddGoalScreenState extends State<AddGoalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _goalNameController = TextEditingController();
  final _durationController = TextEditingController();
  String _selectedCategory = 'Work'; // Default category
  bool _isLoading = false;

  final FirebaseService _firebaseService = FirebaseService();

  /// Handles the logic for adding a new goal.
  Future<void> _handleAddNewGoal() async {
    // Validate the form. If it's not valid, do nothing.
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Show a loading indicator and prevent multiple submissions.
    setState(() => _isLoading = true);

    try {
      // Delegate the database operation to the Firebase service.
      await _firebaseService.addGoal(
        goalName: _goalNameController.text,
        duration: int.parse(_durationController.text),
        category: _selectedCategory,
      );

      // If successful, close the screen.
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      // If an error occurs, show a snackbar and re-enable the form.
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Failed to add goal: ${e.toString()}"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      // ALWAYS ensure the loading state is turned off.
      if (mounted) {
        setState(() => _isLoading = false);
      }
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

              // Category Dropdown
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                decoration: const InputDecoration(
                  labelText: "Category",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: ['Work', 'Study', 'Health', 'Personal', 'Others']
                    .map<DropdownMenuItem<String>>((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    })
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedCategory = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 40),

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
