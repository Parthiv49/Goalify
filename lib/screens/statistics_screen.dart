import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:goalify/models/user_statistics.dart';
import 'package:goalify/services/firebase_service.dart';
import 'package:flutter_heatmap_calendar/flutter_heatmap_calendar.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  final FirebaseService _firebaseService = FirebaseService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Progress'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black,
      ),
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
            return _buildEmptyState();
          }

          final stats = snapshot.data!;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSummaryCards(stats),
                const SizedBox(height: 24),
                _buildChartContainer("Goal Overview", _buildPieChart(stats)),
                const SizedBox(height: 24),
                _buildChartContainer("Task Completion", _buildBarChart(stats)),
                const SizedBox(height: 24),
                _buildChartContainer("Consistency Trend", _buildLineChart(stats)),
                const SizedBox(height: 24),
                _buildChartContainer("Skill Tree", _buildSkillTreeChart()),
                const SizedBox(height: 24),
                _buildHeatMapContainer(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.query_stats, size: 100, color: Colors.grey),
            SizedBox(height: 20),
            Text("No Statistics Yet", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            Text(
              "Start working on your goals and tasks to see your progress visualized here.",
              style: TextStyle(fontSize: 16, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCards(UserStatistics stats) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      // Removed NeverScrollableScrollPhysics to allow GridView to scroll if needed
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _SummaryCard(
          title: 'Current Streak',
          value: stats.currentStreak.toString(),
          icon: Icons.local_fire_department_rounded,
          color: Colors.orange,
        ),
        _SummaryCard(
          title: 'Consistency',
          value: '${(stats.consistencyScore * 100).toStringAsFixed(0)}%',
          icon: Icons.show_chart_rounded,
          color: Colors.blue,
        ),
        _SummaryCard(
          title: 'Goals Done',
          value: stats.goalsCompleted.toString(),
          icon: Icons.check_circle_rounded,
          color: Colors.green,
        ),
        _SummaryCard(
          title: 'Tasks Done',
          value: stats.tasksCompleted.toString(),
          icon: Icons.checklist_rounded,
          color: Colors.purple,
        ),
      ],
    );
  }

  Widget _buildChartContainer(String title, Widget chart) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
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

  Widget _buildPieChart(UserStatistics stats) {
    int goalsNotCompleted = stats.totalGoals - stats.goalsCompleted - stats.activeGoals;

    return PieChart(
      PieChartData(
        sectionsSpace: 4,
        centerSpaceRadius: 40,
        startDegreeOffset: -90,
        sections: [
          if (stats.activeGoals > 0)
            PieChartSectionData(
              value: stats.activeGoals.toDouble(),
              title: '${stats.activeGoals}',
              color: Colors.blueAccent,
              radius: 50,
              titleStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
            ),
          if (stats.goalsCompleted > 0)
            PieChartSectionData(
              value: stats.goalsCompleted.toDouble(),
              title: '${stats.goalsCompleted}',
              color: Colors.green,
              radius: 50,
              titleStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
            ),
          if (goalsNotCompleted > 0)
            PieChartSectionData(
              value: goalsNotCompleted.toDouble(),
              title: '$goalsNotCompleted',
              color: Colors.grey,
              radius: 50,
              titleStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
            ),
        ],
        pieTouchData: PieTouchData(
          touchCallback: (FlTouchEvent event, pieTouchResponse) {
            // Add touch interactions if needed
          },
        ),
      ),
    );
  }

  Widget _buildBarChart(UserStatistics stats) {
    int tasksNotCompleted = stats.totalTasks - stats.tasksCompleted;

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        barGroups: [
          BarChartGroupData(x: 0, barRods: [
            BarChartRodData(
              toY: stats.tasksCompleted.toDouble(),
              gradient: const LinearGradient(
                colors: [Colors.purpleAccent, Colors.deepPurple],
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
              ),
              width: 22,
              borderRadius: BorderRadius.circular(4),
            )
          ]),
          if (tasksNotCompleted > 0)
            BarChartGroupData(x: 1, barRods: [
              BarChartRodData(
                toY: tasksNotCompleted.toDouble(),
                color: Colors.grey.shade300,
                width: 22,
                borderRadius: BorderRadius.circular(4),
              )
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
                  return Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(titles[value.toInt()], style: const TextStyle(fontSize: 12)),
                  );
                }
                return const Text('');
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        gridData: const FlGridData(show: false),
      ),
    );
  }

  Widget _buildLineChart(UserStatistics stats) {
    // This is a placeholder for consistency data.
    // You would need to store historical consistency data to make this meaningful.
    final List<FlSpot> spots = [
      FlSpot(0, 0.5),
      FlSpot(1, 0.7),
      FlSpot(2, 0.6),
      FlSpot(3, 0.8),
      FlSpot(4, stats.consistencyScore),
    ];

    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            gradient: const LinearGradient(
              colors: [Colors.blue, Colors.blueAccent],
            ),
            barWidth: 4,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [Colors.blue.withOpacity(0.3), Colors.blue.withOpacity(0.0)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkillTreeChart() {
    // Placeholder data for the skill tree
    final skills = [
      {'name': 'Planning', 'value': 0.8},
      {'name': 'Execution', 'value': 0.6},
      {'name': 'Consistency', 'value': 0.9},
      {'name': 'Adaptability', 'value': 0.4},
    ];

    return PieChart(
      PieChartData(
        sectionsSpace: 4,
        centerSpaceRadius: 40,
        startDegreeOffset: -90,
        sections: List.generate(skills.length, (index) {
          final skill = skills[index];
          return PieChartSectionData(
            value: (skill['value'] as double) * 100,
            title: skill['name'] as String,
            color: Colors.primaries[index % Colors.primaries.length],
            radius: 50,
            titleStyle: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.white,
              fontSize: 12,
            ),
          );
        }),
      ),
    );
  }

  Widget _buildHeatMapContainer() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Activity Heatmap", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            StreamBuilder<Map<DateTime, int>>(
              stream: _firebaseService.getCompletionDates(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text("Error: ${snapshot.error}"));
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(child: Text("No activity data yet."));
                }

                return HeatMapCalendar(
                  datasets: snapshot.data,
                  colorMode: ColorMode.opacity,
                  showColorTip: false,
                  colorsets: const {
                    1: Colors.green,
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _SummaryCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 28, color: color),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
