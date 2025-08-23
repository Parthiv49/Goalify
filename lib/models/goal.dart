import 'package:cloud_firestore/cloud_firestore.dart';

class Goal {
  final String id;
  final String title;
  final String duration;
  final DateTime endDate;
  final String category;
  final List<Map<String, dynamic>> roadmap;
  final bool isPinned;
  final String userId;
  final Timestamp createdAt;
  final int difficulty;
  final DateTime? lastRoadmapSuggestionDate;
  double progress;

  Goal({
    required this.id,
    required this.title,
    required this.duration,
    required this.endDate,
    required this.category,
    required this.roadmap,
    this.isPinned = false,
    required this.userId,
    required this.createdAt,
    this.difficulty = 3,
    this.lastRoadmapSuggestionDate,
    this.progress = 0.0,
  });

  factory Goal.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    List<Map<String, dynamic>> roadmapData = [];

    if (data['roadmap'] != null) {
      // Check if the roadmap is a String (old format) and migrate it.
      if (data['roadmap'] is String) {
        final oldRoadmapText = data['roadmap'] as String;
        final lines = oldRoadmapText.split('\n').where((line) => line.trim().isNotEmpty).toList();
        
        // Convert the old string roadmap into the new structured format.
        roadmapData = [
          {
            'title': 'Legacy Roadmap',
            'tasks': lines.map((line) => {'task': line, 'isCompleted': false}).toList()
          }
        ];
      } else {
        // Otherwise, assume it's the new structured format.
        roadmapData = List<Map<String, dynamic>>.from(data['roadmap']);
      }
    }

    DateTime endDate;
    if (data['endDate'] != null) {
      endDate = (data['endDate'] as Timestamp).toDate();
    } else {
      final createdAt = (data['createdAt'] as Timestamp? ?? Timestamp.now()).toDate();
      final durationInDays = int.tryParse((data['duration'] ?? '0').replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
      endDate = createdAt.add(Duration(days: durationInDays));
    }

    return Goal(
      id: doc.id,
      title: data['title'] ?? '',
      duration: data['duration'] ?? '',
      endDate: endDate,
      category: data['category'] ?? '',
      roadmap: roadmapData,
      isPinned: data['isPinned'] ?? false,
      userId: data['userId'] ?? '',
      createdAt: data['createdAt'] ?? Timestamp.now(),
      difficulty: data['difficulty'] ?? 3,
      lastRoadmapSuggestionDate: data['lastRoadmapSuggestionDate'] != null
          ? (data['lastRoadmapSuggestionDate'] as Timestamp).toDate()
          : null,
      progress: (data['progress'] ?? 0.0).toDouble(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'duration': duration,
      'endDate': Timestamp.fromDate(endDate),
      'category': category,
      'roadmap': roadmap,
      'isPinned': isPinned,
      'userId': userId,
      'createdAt': createdAt,
      'difficulty': difficulty,
      'lastRoadmapSuggestionDate': lastRoadmapSuggestionDate != null
          ? Timestamp.fromDate(lastRoadmapSuggestionDate!)
          : null,
      'progress': progress,
    };
  }
}
