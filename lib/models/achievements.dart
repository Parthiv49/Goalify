import 'package:flutter/material.dart';

class Achievement {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final int points;
  final DateTime? unlockedDate;

  Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    this.points = 10,
    this.unlockedDate,
  });

  factory Achievement.fromMap(Map<String, dynamic> data) {
    return Achievement(
      id: data['id'],
      title: data['title'],
      description: data['description'],
      icon: IconData(data['icon'], fontFamily: 'MaterialIcons'),
      points: data['points'] ?? 10,
      unlockedDate: data['unlockedDate']?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'icon': icon.codePoint,
      'points': points,
      'unlockedDate': unlockedDate,
    };
  }
}
