import 'package:flutter/material.dart';
import 'package:goalify/providers/user_provider.dart';
import 'package:provider/provider.dart';

class MotivationalFeedback extends StatelessWidget {
  const MotivationalFeedback({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<UserProvider>(
      builder: (context, userProvider, child) {
        if (userProvider.isLoadingGoals) {
          return const Center(child: CircularProgressIndicator());
        }

        if (userProvider.motivationalMessage == null) {
          return const SizedBox.shrink();
        }

        return Container(
          padding: const EdgeInsets.all(16.0),
          margin: const EdgeInsets.symmetric(vertical: 10.0),
          decoration: BoxDecoration(
            color: Colors.deepPurple.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10.0),
            border: Border.all(color: Colors.deepPurple),
          ),
          child: Text(
            userProvider.motivationalMessage!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.deepPurple,
            ),
          ),
        );
      },
    );
  }
}
