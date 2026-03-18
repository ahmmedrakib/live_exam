import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'result_screen.dart';

class StudentResultsScreen extends StatelessWidget {
  const StudentResultsScreen({super.key});

  String formatDateTime(dynamic submittedAt) {
    if (submittedAt is Timestamp) {
      DateTime dt = submittedAt.toDate();
      return "${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} "
          "${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";
    }
    return submittedAt.toString();
  }

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser!.uid;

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
            title: const Text("My Results", style: TextStyle(color: Colors.white)),
            centerTitle: true,
          ),
        ),
      ),



      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('exam_attempts')
            .where('studentId', isEqualTo: userId)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final attempts = snapshot.data!.docs;
          if (attempts.isEmpty) return const Center(child: Text("⚠️ No results yet"));

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: attempts.length,
            itemBuilder: (context, index) {
              final attemptDoc = attempts[index];
              final attemptData = attemptDoc.data() as Map<String, dynamic>;
              final examId = attemptData['examId'];

              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance.collection('exams').doc(examId).get(),
                builder: (context, examSnap) {
                  String examTitle = examId;
                  if (examSnap.hasData && examSnap.data != null && examSnap.data!.data() != null) {
                    var examData = examSnap.data!.data() as Map<String, dynamic>;
                    examTitle = examData['title'] ?? examId;
                  }

                  return Card(
                    elevation: 6,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    child: ListTile(
                      title: Text(examTitle, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text("Submitted At: ${formatDateTime(attemptData['submittedAt'])}"),
                      trailing: ElevatedButton.icon(
                        icon: const Icon(Icons.visibility),
                        label: const Text("View Result"),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => ResultScreen(examId: examId)),
                          );
                        },
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
