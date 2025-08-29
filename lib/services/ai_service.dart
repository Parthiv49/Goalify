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
      final text = jsonResponse['candidates'][0]['content']['parts'][0]['text'];
      return text.replaceAll('```json', '').replaceAll('```', '').trim();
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
         c. For EACH week, ensure the LAST task is an "Assessment Test" with "isAssessment": true. Users must score at least 60% on this test to pass.

      Do NOT combine weeks (e.g., "Week 4-8"). Each week should be a separate object in the array.
      Do NOT include any introductory text, explanations, or markdown formatting. Only the raw JSON array.

      Example:
      [
        {
          "title": "Week 1: Foundation",
          "tasks": [
            {"task": "Define project scope", "isCompleted": false},
            {"task": "Set up development environment", "isCompleted": false},
            {"task": "Week 1 Assessment Test", "isCompleted": false, "isAssessment": true, "highestAssessmentScore": 0.0, "pointsAwarded": 0}
          ]
        },
        {
          "title": "Week 2: Core Development",
          "tasks": [
            {"task": "Build the authentication module", "isCompleted": false},
            {"task": "Design the database schema", "isCompleted": false},
            {"task": "Week 2 Assessment Test", "isCompleted": false, "isAssessment": true, "highestAssessmentScore": 0.0, "pointsAwarded": 0}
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
      String goalTitle, String category, List<String> relatedTopics) async {
    String prompt;
    String topicsString = relatedTopics.join(', ');

    if (category.toLowerCase() == 'study') {
      prompt = """
      Generate 5 multiple choice questions for a mock test on the topic "$goalTitle", specifically covering the following related topics: $topicsString. The questions should be similar to what would be asked in the actual exam, not questions about the exam itself.
      The output must be a clean, parsable JSON array of objects, where each object represents a question and contains:
      1. A "question" (string).
      2. An "options" (array of strings).
      3. An "answer" (integer) representing the index of the correct option.

      Do NOT include any introductory text, explanations, or markdown formatting. Only the raw JSON array.
    """;
    } else {
      prompt = """
      Generate 5 multiple choice questions to assess the user's current knowledge on the topic "$goalTitle", specifically covering the following related topics: $topicsString.
      The output must be a clean, parsable JSON array of objects, where each object represents a question and contains:
      1. A "question" (string).
      2. An "options" (array of strings).
      3. An "answer" (integer) representing the index of the correct option.

      Do NOT include any introductory text, explanations, or markdown formatting. Only the raw JSON array.
    """;
    }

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

  Future<Map<String, dynamic>> feasibilityCheck(
      String goalTitle, String duration, String category) async {
    final prompt = """
      Analyze the feasibility of the goal "$goalTitle" to be completed within $duration days.
      The goal category is "$category".

      Your analysis should result in one of two outcomes:
      1.  **Feasible**: The goal is achievable within the duration.
      2.  **Unfeasible**: The goal is unrealistic for the given duration.

      Return a JSON object with two keys:
      - "status" (string): "feasible" or "unfeasible".
      - "reason" (string): 
        - If "feasible", an empty string.
        - If "unfeasible", an explanation of why the goal is unrealistic and a suggestion to extend the duration.

      Do NOT include any markdown formatting. Only return the raw JSON object.
    """;

    final String response = await _makeApiCall(prompt);
    try {
      return jsonDecode(response);
    } catch (e) {
      print("Error decoding feasibility check JSON: $e");
      // Fallback to a safe default
      return {"status": "feasible", "reason": ""};
    }
  }

  Future<List<Map<String, dynamic>>> generateSubTasks(
      String goalTitle, String taskTitle) async {
    // Do not generate sub-tasks for assessment tasks
    if (taskTitle.toLowerCase().contains('assessment test')) {
      return [];
    }

    final prompt = """
      For the goal "$goalTitle", break down the task "$taskTitle" into smaller, manageable sub-tasks. 
      Generate a variable number of sub-tasks, up to a maximum of 5, depending on the complexity of the task.
      The output must be a clean, parsable JSON array of objects, where each object represents a sub-task and contains:
      1. A "task" (string) describing the action.
      2. An "isCompleted" (boolean) set to false.

      Do NOT include any introductory text, explanations, or markdown formatting. Only the raw JSON array.

      Example:
      [
        {"task": "Sub-task 1", "isCompleted": false},
        {"task": "Sub-task 2", "isCompleted": false}
      ]
    """;

    final String response = await _makeApiCall(prompt);
    final cleanedResponse =
        response.replaceAll('```json', '').replaceAll('```', '').trim();

    try {
      final decoded = jsonDecode(cleanedResponse) as List;
      return List<Map<String, dynamic>>.from(decoded);
    } catch (e) {
      print("Error decoding sub-tasks JSON: $e");
      print("Raw AI Response: $response");
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getResourceRecommendations(
      String goalTitle, String task) async {
    final prompt = """
    As an expert on the topic of "$goalTitle", generate 3-5 relevant search queries for the task "$task".
    These queries will be used to search on Google and YouTube.

    Your response MUST follow these rules:
    1.  Create a mix of queries suitable for general web searches and video searches.
    2.  The queries should be concise and effective for finding tutorials, articles, and videos.
    3.  The output MUST be a clean, parsable JSON array of objects. Each object must have:
        a. "title" (string): A descriptive title for the search (e.g., "Find Articles on Time Management").
        b. "query" (string): The actual search query (e.g., "time management techniques for professionals").
        c. "type" (string): Either "web" for Google search or "video" for YouTube search.

    Do NOT include any introductory text, explanations, or markdown formatting. Only return the raw JSON array.

    Example:
    [
      {"title": "Search for beginner tutorials", "query": "getting started with $task", "type": "web"},
      {"title": "Find video guides", "query": "$task tutorial for beginners", "type": "video"},
      {"title": "Explore advanced topics", "query": "advanced ${task.split(' ').last} techniques", "type": "web"}
    ]
    """;

    final String response = await _makeApiCall(prompt);
    final cleanedResponse =
        response.replaceAll('```json', '').replaceAll('```', '').trim();

    try {
      final decoded = jsonDecode(cleanedResponse) as List;
      return List<Map<String, dynamic>>.from(decoded);
    } catch (e) {
      print("Error decoding resource recommendations JSON: $e");
      print("Raw AI Response: $response");
      return [];
    }
  }


  Future<String> getMotivationalMessage(Map<String, dynamic> stats) async {
    final prompt = """
      Based on the following user statistics, generate a short, personalized motivational message (1-2 sentences).
      Each time you generate a message, try to make it different from the previous ones.
      - If the user is doing well (high completion rates, good streak), be encouraging and celebratory.
      - If the user is struggling (low completion rates, broken streak), be supportive and gently nudge them to get back on track.

      Stats:
      ${jsonEncode(stats)}

      Only return the motivational message, with no extra commentary.
    """;
    return await _makeApiCall(prompt);
  }

  Future<String> getMotivationalQuote(String goalCategory) async {
    final prompt = """
      Generate a short, motivational quote relevant to the goal category "$goalCategory".
      The quote should be inspiring and encourage the user to keep working on their goal.
      Only return the quote, with no extra commentary.
    """;
    return await _makeApiCall(prompt);
  }
}
