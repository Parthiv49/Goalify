import 'package:flutter/material.dart';
import 'package:goalify/models/goal.dart';
import 'package:goalify/providers/goal_provider.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:collection/collection.dart'; // Required for firstWhereOrNull

class GoalDetailScreen extends StatefulWidget {
  final String goalId;

  const GoalDetailScreen({super.key, required this.goalId});

  @override
  State<GoalDetailScreen> createState() => _GoalDetailScreenState();
}

class _GoalDetailScreenState extends State<GoalDetailScreen> {
  // State to track which task's sub-tasks are expanded.
  // The key will be a unique identifier: "weekIndex-taskIndex"
  final Map<String, bool> _isExpanded = {};

  @override
  Widget build(BuildContext context) {
    final goalProvider = Provider.of<GoalProvider>(context);

    return StreamBuilder<Goal>(
      stream: goalProvider.getGoalStream(widget.goalId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          // If there's an error, but we have data, display the data.
          // Otherwise, show an error message and pop.
          if (snapshot.hasData) {
            // Continue with existing data
          } else {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              Navigator.of(context).pop();
            });
            return const Scaffold(
              body: Center(child: Text('Error loading goal details.')),
            );
          }
        }
        if (!snapshot.hasData) {
          // If no data and not waiting, it means the goal was likely deleted or doesn't exist.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.of(context).pop();
          });
          return const Scaffold(
            body: Center(child: Text('Goal not found.')),
          );
        }

        final goal = snapshot.data!;

        return Scaffold(
          appBar: AppBar(
            title: Text(goal.title),
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () =>
                    _showDifficultyDialog(context, goalProvider, goal), // Pass the goal object
              ),
            ],
          ),
          body: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Category: ${goal.category}',
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text(
                  'Duration: ${goal.duration} days',
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text(
                  'Difficulty: ${goal.difficulty}',
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value: goal.progress,
                  backgroundColor: Colors.grey[300],
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Colors.deepPurple,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${(goal.progress * 100).toStringAsFixed(0)}% Complete',
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Roadmap',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: goalProvider.isGeneratingRoadmap
                      ? const Center(child: CircularProgressIndicator())
                      : ListView.builder(
                          itemCount: goal.roadmap.length,
                          itemBuilder: (context, weekIndex) {
                            final step = goal.roadmap[weekIndex];
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  step['title'],
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                ...((step['tasks'] as List).asMap().entries.map((
                                  entry,
                                ) {
                                  final taskIndex = entry.key;
                                  final task = entry.value;
                                  final taskKey = "$weekIndex-$taskIndex";
                                  final bool hasSubTasks =
                                      task['subTasks'] != null &&
                                      (task['subTasks'] as List).isNotEmpty;
                                  final bool isCurrentlyExpanded =
                                      _isExpanded[taskKey] ?? false;

                                  // Determine parent task completion based on sub-tasks
                                  bool isParentTaskCompleted = false;
                                  if (hasSubTasks) {
                                    isParentTaskCompleted =
                                        (task['subTasks'] as List).every(
                                          (st) => st['isCompleted'],
                                        );
                                  } else {
                                    isParentTaskCompleted = task['isCompleted'];
                                  }

                                  // Determine if the major task is locked based on the previous major task's completion
                                  final bool isMajorTaskLocked =
                                      !goalProvider.isTaskUnlocked(goal, weekIndex, taskIndex);

                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: ListTile(
                                              title: Text(task['task']),
                                              subtitle: (task['isAssessment'] ?? false) && (task['highestAssessmentScore'] != null)
                                                  ? Text(
                                                      'Highest Score: ${(task['highestAssessmentScore'] * 100).toStringAsFixed(0)}%',
                                                      style: TextStyle(
                                                        color: (task['highestAssessmentScore'] ?? 0.0) >= 0.6
                                                            ? Colors.green
                                                            : Colors.red,
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                    )
                                                  : null,
                                              leading: Icon(
                                                (task['isAssessment'] ?? false)
                                                    ? Icons.quiz_outlined // Attractive icon for assessment
                                                    : isParentTaskCompleted
                                                        ? Icons.check_circle
                                                        : isMajorTaskLocked
                                                            ? Icons.lock
                                                            : Icons.radio_button_unchecked,
                                                color: (task['isAssessment'] ?? false)
                                                    ? ((task['highestAssessmentScore'] ?? 0.0) >= 0.6 ? Colors.green : Colors.orange)
                                                    : isParentTaskCompleted
                                                        ? Colors.green
                                                        : isMajorTaskLocked
                                                            ? Colors.grey
                                                            : Colors.grey,
                                              ),
                                              onTap: (task['isAssessment'] ?? false)
                                                  ? () {
                                                      if (isMajorTaskLocked) {
                                                        showDialog(
                                                          context: context,
                                                          builder: (context) => AlertDialog(
                                                            title: const Text('Task Locked'),
                                                            content: const Text('Please complete the previous task to unlock this assessment.'),
                                                            actions: [
                                                              TextButton(
                                                                onPressed: () => Navigator.pop(context),
                                                                child: const Text('OK'),
                                                              ),
                                                            ],
                                                          ),
                                                        );
                                                      } else {
                                                        // Directly trigger assessment for assessment tasks if unlocked
                                                        goalProvider.handleAssessmentTaskCompletion(
                                                          context: context,
                                                          goalId: widget.goalId,
                                                          weekIndex: weekIndex,
                                                          taskIndex: taskIndex,
                                                          taskTitle: task['task'],
                                                          goalName: goal.title,
                                                          category: goal.category,
                                                        );
                                                      }
                                                    }
                                                  : null, // Disable tap for regular tasks
                                            ),
                                          ),
                                          // Button to get resource recommendations (only for non-assessment tasks)
                                          if (!(task['isAssessment'] ?? false))
                                            IconButton(
                                              icon: const Icon(
                                                Icons.lightbulb_outline,
                                              ),
                                              onPressed: isMajorTaskLocked
                                                  ? null
                                                  : () {
                                                      final recommendationsFuture =
                                                          goalProvider
                                                              .getResourceRecommendations(
                                                        widget.goalId,
                                                        weekIndex,
                                                        taskIndex,
                                                      );
                                                      _showResourceRecommendationsDialog(
                                                        context,
                                                        recommendationsFuture,
                                                      );
                                                    },
                                            ),
                                          // Button to generate or expand/collapse sub-tasks (only for non-assessment tasks)
                                          if (!(task['isAssessment'] ?? false))
                                            if (goalProvider.isGeneratingSubTasks &&
                                                _isExpanded[taskKey] == true)
                                              const CircularProgressIndicator()
                                            else
                                              IconButton(
                                                icon: Icon(
                                                  hasSubTasks
                                                      ? (isCurrentlyExpanded
                                                          ? Icons.expand_less
                                                          : Icons.expand_more)
                                                      : Icons.add_circle_outline,
                                                ),
                                                onPressed: isMajorTaskLocked
                                                    ? null // Disable for locked tasks
                                                    : () {
                                                        setState(() {
                                                          if (hasSubTasks) {
                                                            final isExpanded = !(_isExpanded[taskKey] ?? false);
                                                            _isExpanded.clear();
                                                            if (isExpanded) {
                                                              _isExpanded[taskKey] = true;
                                                            }
                                                          } else {
                                                            _isExpanded.clear();
                                                            _isExpanded[taskKey] = true;
                                                            goalProvider.generateSubTasks(
                                                              widget.goalId,
                                                              weekIndex,
                                                              taskIndex,
                                                            );
                                                          }
                                                        });
                                                      },
                                              ),
                                        ],
                                      ),
                                      // Animated visibility for sub-tasks (only for non-assessment tasks)
                                      if (hasSubTasks && !(task['isAssessment'] ?? false))
                                        AnimatedCrossFade(
                                          firstChild: Container(),
                                          secondChild: Padding(
                                            padding: const EdgeInsets.only(
                                              left: 32.0,
                                            ),
                                            child: Column(
                                              children: (task['subTasks'] as List)
                                                  .asMap()
                                                  .entries
                                                  .map((subTaskEntry) {
                                                final subTaskIndex =
                                                    subTaskEntry.key;
                                                final subTask =
                                                    subTaskEntry.value;
                                                final bool isOptional = subTask['isOptional'] ?? false;

                                                // A subtask is locked if the previous subtask has never been completed,
                                                // or if the parent major task is locked.
                                                bool isSubTaskLocked = isMajorTaskLocked;
                                                if (!isSubTaskLocked && subTaskIndex > 0) {
                                                  final previousSubTask = (task['subTasks'] as List)[subTaskIndex - 1];
                                                  if (!(previousSubTask['wasCompleted'] ?? false)) {
                                                    isSubTaskLocked = true;
                                                  }
                                                }

                                                if (isOptional) {
                                                  return ListTile(
                                                    title: Text(subTask['task']),
                                                    leading: const Icon(Icons.info_outline, color: Colors.blue),
                                                  );
                                                }

                                                return CheckboxListTile(
                                                  title: Text(subTask['task']),
                                                  value: subTask['isCompleted'],
                                                  onChanged: isSubTaskLocked
                                                      ? null
                                                      : (bool? value) {
                                                          goalProvider
                                                              .toggleSubTaskCompletion(
                                                            context,
                                                            widget.goalId,
                                                            weekIndex,
                                                            taskIndex,
                                                            subTaskIndex,
                                                          );
                                                        },
                                                  controlAffinity: ListTileControlAffinity.platform,
                                                  secondary: isSubTaskLocked ? const Icon(Icons.lock, color: Colors.grey) : null,
                                                );
                                              }).toList(),
                                            ),
                                          ),
                                          crossFadeState: isCurrentlyExpanded
                                              ? CrossFadeState.showSecond
                                              : CrossFadeState.showFirst,
                                          duration: const Duration(
                                            milliseconds: 100,
                                          ),
                                        ),
                                    ],
                                  );
                                }).toList()),
                                const SizedBox(height: 20),
                              ],
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showDifficultyDialog(
    BuildContext context,
    GoalProvider goalProvider,
    Goal goal, // Changed to accept Goal object
  ) {
    int selectedDifficulty = goal.difficulty; // Use the passed goal object
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Adjust Difficulty'),
          content: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return SizedBox(
                height: 100,
                child: Slider(
                  value: selectedDifficulty.toDouble(),
                  min: 1,
                  max: 5,
                  divisions: 4,
                  label: selectedDifficulty.toString(),
                  onChanged: (double value) {
                    setState(() {
                      selectedDifficulty = value.toInt();
                    });
                  },
                ),
              );
            },
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('Save'),
              onPressed: () {
                goalProvider.adjustDifficulty(
                  context,
                  goal.id, // Use goal.id
                  selectedDifficulty,
                );
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  void _showResourceRecommendationsDialog(
    BuildContext context,
    Future<List<Map<String, dynamic>>> recommendationsFuture,
  ) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Resource Recommendations'),
          content: SizedBox(
            width: double.maxFinite,
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: recommendationsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  return const Text(
                    'Could not generate search recommendations. Please try again later.',
                  );
                } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Text("No recommendations found for this task.");
                } else {
                  final recommendations = snapshot.data!;
                  return ListView.builder(
                    shrinkWrap: true,
                    itemCount: recommendations.length,
                    itemBuilder: (BuildContext context, int index) {
                      final recommendation = recommendations[index];
                      final String type = recommendation['type'] ?? 'web';
                      final String query = recommendation['query'] ?? '';
                      final IconData icon = type == 'video'
                          ? Icons.video_library_outlined
                          : Icons.search;
                      final String searchEngine =
                          type == 'video' ? 'YouTube' : 'Google';

                      return ListTile(
                        title: Text(recommendation['title']),
                        leading: Icon(icon),
                        subtitle: Text('Search on $searchEngine'),
                        onTap: () async {
                          final String baseUrl = type == 'video'
                              ? 'https://www.youtube.com/results?search_query='
                              : 'https://www.google.com/search?q=';
                          final String encodedQuery =
                              Uri.encodeComponent(query);
                          final url = Uri.parse('$baseUrl$encodedQuery');

                          if (await canLaunchUrl(url)) {
                            await launchUrl(url);
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Could not launch search for "$query"'),
                              ),
                            );
                          }
                        },
                      );
                    },
                  );
                }
              },
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Close'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }
}
