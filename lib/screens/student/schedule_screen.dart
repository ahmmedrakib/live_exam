import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    DateTime now = DateTime.now();

    return Scaffold(
      backgroundColor: Colors.indigo.shade50,

      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(120),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(bottomRight: Radius.circular(1000)),
          child: AppBar(
            backgroundColor: Colors.indigo,
            elevation: 8,
            iconTheme: const IconThemeData(color: Colors.white, size: 30),
            title: const Text("Exam Schedule", style: TextStyle(color: Colors.white)),
            centerTitle: true,
          ),
        ),
      ),



      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('exams').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final exams = snapshot.data!.docs;

          // 🔹 Filter upcoming exams (examDate > now)
          final upcomingExams = exams.where((doc) {
            var data = doc.data() as Map<String, dynamic>;
            if (data['examDate'] is Timestamp) {
              DateTime examDate = (data['examDate'] as Timestamp).toDate();
              return examDate.isAfter(now);
            }
            return false;
          }).toList();

          if (upcomingExams.isEmpty) {
            return const Center(child: Text("⚠️ No upcoming exams"));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: upcomingExams.length,
            itemBuilder: (context, index) {
              var examData = upcomingExams[index].data() as Map<String, dynamic>;
              DateTime examDate = (examData['examDate'] as Timestamp).toDate();

              return Card(
                elevation: 6,
                margin: const EdgeInsets.symmetric(vertical: 8),
                child: ListTile(
                  title: Text(
                    examData['title'] ?? "Untitled Exam",
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  subtitle: Text(
                    "Date: ${examDate.year}-${examDate.month.toString().padLeft(2, '0')}-${examDate.day.toString().padLeft(2, '0')} "
                        "Time: ${examDate.hour.toString().padLeft(2, '0')}:${examDate.minute.toString().padLeft(2, '0')}",
                  ),
                  leading: const Icon(Icons.schedule, color: Colors.orange),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
