import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  @override
  Widget build(BuildContext context) {
    return  Scaffold(
      appBar: AppBar(title: const Text('Statistics')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildContainer("Progress Over Time (Line Chart)", _buildLineChart()),
            const SizedBox(height: 20 ),
            _buildContainer("Tasks Completed Per Day (Bar Chart)", _buildBarChart()),
            const SizedBox(height: 20),
            _buildContainer("Goal Category Distribution (Pie Chart)", _buildPieChart()),
            const SizedBox(height: 20),
            _buildContainer("Goal Strength Radar (Simulated)", _buildRadarChart()),
          ],
        ),
      ),
    );
  }

  Widget _buildContainer(String title, Widget chart) {
    return Card(
      elevation: 15,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.yellow[50],
          borderRadius: BorderRadius.circular(16),
          //boxShadow: [BoxShadow(blurRadius: 5, color: Colors.grey.shade300, offset: Offset(10,10))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            SizedBox(height: 200, child: chart),
          ],
        ),
      ),
    );
  }

  /// 1. Line Chart
  Widget _buildLineChart() {
    return LineChart(
      LineChartData(
        titlesData: FlTitlesData(show: true),
        gridData: FlGridData(show: false),
        borderData: FlBorderData(show: true),
        lineBarsData: [
          LineChartBarData(
            spots: [
              FlSpot(1, 20),
              FlSpot(2, 40),
              FlSpot(3, 35),
              FlSpot(4, 60),
              FlSpot(5, 75),
              FlSpot(6, 80),
              FlSpot(7, 100),
            ],
            isCurved: true,
            color: Colors.blue,
            dotData: FlDotData(show: true),
            belowBarData: BarAreaData(show: true, color: Colors.blue.withOpacity(0.3)),
          )
        ],
      ),
    );
  }

  /// 2. Bar Chart
  Widget _buildBarChart() {
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        barGroups: [
          BarChartGroupData(x: 0, barRods: [
            BarChartRodData(toY: 5, color: Colors.teal, width: 16)
          ]),
          BarChartGroupData(x: 1, barRods: [
            BarChartRodData(toY: 8, color: Colors.teal, width: 16)
          ]),
          BarChartGroupData(x: 2, barRods: [
            BarChartRodData(toY: 6, color: Colors.teal, width: 16)
          ]),
          BarChartGroupData(x: 3, barRods: [
            BarChartRodData(toY: 10, color: Colors.teal, width: 16)
          ]),
          BarChartGroupData(x: 4, barRods: [
            BarChartRodData(toY: 7, color: Colors.teal, width: 16)
          ]),
        ],
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: true, getTitlesWidget: (value, _) {
              const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
              return Text(days[value.toInt()]);
            }),
          ),
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
      ),
    );
  }

  /// 3. Pie Chart
  Widget _buildPieChart() {
    return PieChart(
      PieChartData(
        sectionsSpace: 4,
        centerSpaceRadius: 30,
        sections: [
          PieChartSectionData(
              title: 'Work', value: 40, color: Colors.orange, radius: 50),
          PieChartSectionData(
              title: 'Study', value: 30, color: Colors.blue, radius: 50),
          PieChartSectionData(
              title: 'Health', value: 20, color: Colors.green, radius: 50),
          PieChartSectionData(
              title: 'Others', value: 10, color: Colors.purple, radius: 50),
        ],
      ),
    );
  }

  /// 4. Radar Chart Simulation (Using Line Chart)
  Widget _buildRadarChart() {
    final categories = ['Focus', 'Consistency', 'Time', 'Effort', 'Balance'];
    final values = [4.5, 3.8, 4.2, 3.5, 4.0]; // out of 5

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: 4,
        minY: 0,
        maxY: 5,
        lineBarsData: [
          LineChartBarData(
            spots: List.generate(
              values.length,
                  (i) => FlSpot(i.toDouble(), values[i]),
            ),
            isCurved: true,
            dotData: FlDotData(show: true),
            color: Colors.red,
            belowBarData: BarAreaData(show: true, color: Colors.red.withOpacity(0.3)),
          )
        ],
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, _) => Text(categories[value.toInt()],
                  style: const TextStyle(fontSize: 10)),
            ),
          ),
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(show: false),
      ),
    );
  }
}