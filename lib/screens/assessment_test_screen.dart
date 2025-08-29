import 'dart:async';
import 'package:flutter/material.dart';
import 'package:goalify/providers/goal_provider.dart';
import 'package:goalify/screens/mainnavigation_screen.dart';
import 'package:provider/provider.dart';
import 'package:goalify/services/ai_service.dart';// <- Make sure this exists

class AssessmentTestScreen extends StatefulWidget {
  final String goalName;
  final int duration;
  final String category;

  const AssessmentTestScreen({
    super.key,
    required this.goalName,
    required this.duration,
    required this.category,
  });

  @override
  State<AssessmentTestScreen> createState() => _AssessmentTestScreenState();
}

class _AssessmentTestScreenState extends State<AssessmentTestScreen> {
  final AIService _aiService = AIService();
  bool _isLoading = true;
  int _correctAnswers = 0;
  int _currentQuestionIndex = 0;
  List<Map<String, dynamic>> _questions = [];
  int? _selectedOption;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _fetchQuestions();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _fetchQuestions() async {
    try {
      final questions = await _aiService.generateMockTestQuestions(widget.goalName, widget.category);
      if (mounted) {
        setState(() {
          _questions = questions;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error fetching questions: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load questions: $e')),
        );
        Navigator.of(context).pop();
      }
    }
  }

  void _nextQuestion() {
    if (_selectedOption == null) return;

    if (_selectedOption == _questions[_currentQuestionIndex]['answer']) {
      _correctAnswers++;
    }

    if (_currentQuestionIndex < _questions.length - 1) {
      setState(() {
        _currentQuestionIndex++;
        _selectedOption = null;
      });
    } else {
      _submitTest();
    }
  }

  String _getDifficultyFromScore() {
    double score = _correctAnswers / _questions.length;
    if (score <= 0.2) return '5'; // Very Hard
    if (score <= 0.4) return '4'; // Hard
    if (score <= 0.6) return '3'; // Medium
    if (score <= 0.8) return '2'; // Easy
    return '1'; // Very Easy
  }

  Future<void> _submitTest() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      await Provider.of<GoalProvider>(context, listen: false).addGoal(
        title: widget.goalName,
        duration: widget.duration.toString(),
        difficulty: _getDifficultyFromScore(),
        category: widget.category,
      );

      if (mounted) {
        setState(() => _isLoading = false);
        Future.microtask(() {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
            (route) => false,
          );
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Failed to add goal: ${e.toString()}"),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Assessment Test'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_questions.isEmpty) {
      return const Center(child: Text('No questions available.'));
    }

    final question = _questions[_currentQuestionIndex];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Question ${_currentQuestionIndex + 1}/${_questions.length}',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            question['question'],
            style: const TextStyle(fontSize: 18),
          ),
          const SizedBox(height: 24),
          ...List.generate(
            question['options'].length,
            (index) => RadioListTile<int>(
              title: Text(question['options'][index]),
              value: index,
              groupValue: _selectedOption,
              onChanged: (value) => setState(() => _selectedOption = value),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _nextQuestion,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              textStyle: const TextStyle(fontSize: 18),
            ),
            child: Text(
              _currentQuestionIndex < _questions.length - 1 ? 'Next' : 'Submit',
            ),
          ),
        ],
      ),
    );
  }
}
