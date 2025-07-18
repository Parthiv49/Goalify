import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:goalify/models/user_statistics.dart';
import 'package:goalify/services/firebase_service.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  // Use a single instance of the service.
  final FirebaseService _firebaseService = FirebaseService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Progress'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      // Use a StreamBuilder to listen for real-time statistics updates.
      body: StreamBuilder<UserStatistics>(
        stream: _firebaseService.getUserStatistics(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }
          if (!snapshot.hasData || snapshot.data!.totalGoals == 0) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.query_stats, size: 80, color: Colors.grey),
                    SizedBox(height: 20),
                    Text("No Statistics Yet", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    SizedBox(height: 10),
                    Text("Complete a few goals and tasks to see your progress visualized here.", style: TextStyle(fontSize: 16, color: Colors.grey), textAlign: TextAlign.center),
                  ],
                ),
              ),
            );
          }

          final stats = snapshot.data!;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildSummaryCards(stats),
                const SizedBox(height: 20),
                _buildContainer("Goal Overview", _buildPieChart(stats)),
                const SizedBox(height: 20),
                _buildContainer("Task Completion", _buildBarChart(stats)),
              ],
            ),
          );
        },
      ),
    );
  }

  // A new widget for high-level summary cards.
  Widget _buildSummaryCards(UserStatistics stats) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _SummaryCard(title: 'Current Streak', value: stats.currentStreak.toString(), icon: Icons.local_fire_department_rounded, color: Colors.orange),
        _SummaryCard(title: 'Consistency', value: '${(stats.consistencyScore * 100).toStringAsFixed(0)}%', icon: Icons.show_chart_rounded, color: Colors.blue),
        _SummaryCard(title: 'Goals Done', value: stats.goalsCompleted.toString(), icon: Icons.check_circle_rounded, color: Colors.green),
        _SummaryCard(title: 'Tasks Done', value: stats.tasksCompleted.toString(), icon: Icons.checklist_rounded, color: Colors.purple),
      ],
    );
  }

  Widget _buildContainer(String title, Widget chart) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            SizedBox(height: 200, child: chart),
          ],
        ),
      ),
    );
  }

  /// Builds the Pie Chart with real data.
  Widget _buildPieChart(UserStatistics stats) {
    int goalsNotCompleted = stats.totalGoals - stats.goalsCompleted - stats.activeGoals;

    return PieChart(
      PieChartData(
        sectionsSpace: 4,
        centerSpaceRadius: 40,
        sections: [
          if (stats.activeGoals > 0)
            PieChartSectionData(
              value: stats.activeGoals.toDouble(), title: 'Active', color: Colors.blueAccent, radius: 50, titleStyle: const TextStyle(fontWeight: FontWeight.bold)),
          if (stats.goalsCompleted > 0)
            PieChartSectionData(
              value: stats.goalsCompleted.toDouble(), title: 'Completed', color: Colors.green, radius: 50, titleStyle: const TextStyle(fontWeight: FontWeight.bold)),
          if (goalsNotCompleted > 0)
            PieChartSectionData(
              value: goalsNotCompleted.toDouble(), title: 'Archived', color: Colors.grey, radius: 50, titleStyle: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  /// Builds the Bar Chart with real data.
  Widget _buildBarChart(UserStatistics stats) {
    int tasksNotCompleted = stats.totalTasks - stats.tasksCompleted;

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        barGroups: [
          BarChartGroupData(x: 0, barRods: [
            BarChartRodData(toY: stats.tasksCompleted.toDouble(), color: Colors.deepPurple, width: 22)
          ]),
          if (tasksNotCompleted > 0)
            BarChartGroupData(x: 1, barRods: [
              BarChartRodData(toY: tasksNotCompleted.toDouble(), color: Colors.grey.shade300, width: 22)
            ]),
        ],
        titlesData: FlTitlesData(
          show: true,
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              getTitlesWidget: (value, meta) {
                const titles = ['Completed', 'Pending'];
                if (value.toInt() < titles.length) {
                  return Padding(padding: const EdgeInsets.only(top: 8.0), child: Text(titles[value.toInt()], style: const TextStyle(fontSize: 12)));
                }
                return const Text('');
              },
            ),
          ),
        ),
      ),
    );
  }
}

// A helper widget for the summary cards at the top.
class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _SummaryCard({required this.title, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: color.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 32, color: color),
            const Spacer(),
            Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}