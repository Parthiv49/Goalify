import 'dart:convert';
import 'package:goalify/config.dart';
import 'package:http/http.dart' as http;

class AIService {
  final String _apiKey = Config.geminiApiKey;
  final String _apiURL =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent';

  Future<String> _makeApiCall(String prompt) async {
    final response = await http.post(
      Uri.parse('$_apiURL?key=$_apiKey'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt}
            ]
          }
        ]
      }),
    );

    if (response.statusCode == 200) {
      final jsonResponse = jsonDecode(response.body);
      return jsonResponse['candidates'][0]['content']['parts'][0]['text']
          .trim();
    } else {
      throw Exception(
          'Failed to communicate with AI service: ${response.body}');
    }
  }

  Future<String> correctSpelling(String text) async {
    final prompt =
        "Correct any spelling mistakes in the following text, but do not change the meaning or phrasing unless it's grammatically necessary. Only return the corrected text, with no extra commentary: \"$text\"";
    return await _makeApiCall(prompt);
  }

  Future<String> detectCategory(String goalTitle) async {
    final prompt =
        "Detect the most relevant category for the goal: \"$goalTitle\". Choose from: Work, Study, Health, Personal, or Others. Examples of 'Study' goals include 'Learn Flutter' or 'Gate Prep'. Only return the category name.";
    return await _makeApiCall(prompt);
  }

  Future<List<Map<String, dynamic>>> generateRoadmap({
    required String goalTitle,
    required String duration,
    required String category,
    required String difficulty,
  }) async {
    final prompt = """
      Generate a structured roadmap for the goal: "$goalTitle".
      Duration: $duration
      Category: $category
      Difficulty: $difficulty

      The output must be a clean, parsable JSON array of objects, where each object represents a single week and contains:
      1. A "title" (string) for the week (e.g., "Week 1: Foundation").
      2. A "tasks" (array of objects) for that week, where each task object has:
         a. A "task" (string) describing the action.
         b. An "isCompleted" (boolean) set to false.

      Do NOT combine weeks (e.g., "Week 4-8"). Each week should be a separate object in the array.
      Do NOT include any introductory text, explanations, or markdown formatting. Only the raw JSON array.

      Example:
      [
        {
          "title": "Week 1: Foundation",
          "tasks": [
            {"task": "Define project scope", "isCompleted": false},
            {"task": "Set up development environment", "isCompleted": false}
          ]
        },
        {
          "title": "Week 2: Core Development",
          "tasks": [
            {"task": "Build the authentication module", "isCompleted": false},
            {"task": "Design the database schema", "isCompleted": false}
          ]
        }
      ]
    """;

    final String response = await _makeApiCall(prompt);

    // Clean the response to ensure it's valid JSON
    final cleanedResponse = response.replaceAll('```json', '').replaceAll('```', '').trim();

    try {
      final decoded = jsonDecode(cleanedResponse) as List;
      return List<Map<String, dynamic>>.from(decoded);
    } catch (e) {
      print("Error decoding roadmap JSON: $e");
      print("Raw AI Response: $response");
      // Fallback to a simple roadmap if parsing fails
      return [
        {
          "title": "Getting Started",
          "tasks": [
            {"task": goalTitle, "isCompleted": false}
          ]
        }
      ];
    }
  }

  Future<List<Map<String, dynamic>>> generateMockTestQuestions(
      String goalTitle) async {
    final prompt = """
      Generate 5 multiple choice questions for a mock test on the topic "$goalTitle". The questions should be similar to what would be asked in the actual exam, not questions about the exam itself.
      The output must be a clean, parsable JSON array of objects, where each object represents a question and contains:
      1. A "question" (string).
      2. An "options" (array of strings).
      3. An "answer" (integer) representing the index of the correct option.

      Do NOT include any introductory text, explanations, or markdown formatting. Only the raw JSON array.
    """;

    final String response = await _makeApiCall(prompt);
    final cleanedResponse =
        response.replaceAll('```json', '').replaceAll('```', '').trim();

    try {
      final decoded = jsonDecode(cleanedResponse) as List;
      return List<Map<String, dynamic>>.from(decoded);
    } catch (e) {
      print("Error decoding mock test JSON: $e");
      print("Raw AI Response: $response");
      return [];
    }
  }
}
