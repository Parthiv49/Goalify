import '../models/goal_template.dart';

class GoalTemplatesService {
  static List<GoalTemplate> getGoalTemplates() {
    return [
      GoalTemplate(
        id: 'interview-prep',
        title: 'Prepare for an Interview',
        description: 'A plan to prepare for a job interview.',
        category: 'Career',
        duration: '14',
      ),
      GoalTemplate(
        id: 'run-5k',
        title: 'Run a 5k',
        description: 'A training plan to run a 5k in 30 days.',
        category: 'Fitness',
        duration: '30',
      ),
      GoalTemplate(
        id: 'learn-skill',
        title: 'Learn a new Skill',
        description: 'A plan to learn a new skill in 3 months.',
        category: 'Personal Development',
        duration: '90',
      ),
    ];
  }
}
