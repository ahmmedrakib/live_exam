import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AnalyticsDashboardScreen extends StatelessWidget {
  const AnalyticsDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.indigo.shade50,

      // 🔹 AppBar তোমার আগের UI এর মতো
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(120),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(bottomRight: Radius.circular(1000)),
          child: AppBar(
            backgroundColor: Colors.indigo,
            elevation: 8,
            centerTitle: true,
            iconTheme: const IconThemeData(
              color: Colors.white, // 🔹 Back icon color white
              size: 30,
            ),
            title: const Text(
              "Analytics Dashboard",
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),

      body: FutureBuilder<Map<String, dynamic>>(
        future: _getAnalytics(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData) {
            return const Center(child: Text("No analytics data found"));
          }

          var data = snapshot.data!;
          return Padding(
            padding: const EdgeInsets.all(16),
            child: GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              children: [
                buildAnalyticsCard(Icons.assignment, "Total Exams",
                    data['totalExams'].toString(), Colors.blue),
                buildAnalyticsCard(Icons.people, "Total Students",
                    data['totalStudents'].toString(), Colors.green),
                buildAnalyticsCard(Icons.list_alt, "Total Attempts",
                    data['totalAttempts'].toString(), Colors.orange),
                buildAnalyticsCard(Icons.bar_chart, "Average Score",
                    data['averageScore'].toStringAsFixed(2), Colors.purple),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Helper function for card design
  Widget buildAnalyticsCard(
      IconData icon, String title, String value, Color color) {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 10),
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 5),
            Text(value,
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: color)),
          ],
        ),
      ),
    );
  }

  /// Firestore থেকে ডেটা আনা
  Future<Map<String, dynamic>> _getAnalytics() async {
    // Exams count
    var exams = await FirebaseFirestore.instance.collection('exams').get();

    // Students count
    var students = await FirebaseFirestore.instance
        .collection('users')
        .where('role', isEqualTo: 'student')
        .get();

    // Attempts count
    var attempts =
    await FirebaseFirestore.instance.collection('exam_attempts').get();

    // Average Score calculation
    double totalScore = 0;
    int scoredAttempts = 0;

    for (var doc in attempts.docs) {
      var attempt = doc.data() as Map<String, dynamic>;
      if (attempt.containsKey('score')) {
        totalScore += (attempt['score'] as num).toDouble();
        scoredAttempts++;
      }
    }

    double averageScore = scoredAttempts > 0 ? totalScore / scoredAttempts : 0;

    return {
      'totalExams': exams.docs.length,
      'totalStudents': students.docs.length,
      'totalAttempts': attempts.docs.length,
      'averageScore': averageScore,
    };
  }
}
