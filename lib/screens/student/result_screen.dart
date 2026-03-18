import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ResultScreen extends StatelessWidget {
  final String examId;
  const ResultScreen({super.key, required this.examId});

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
    return Scaffold(

      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(120),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(bottomRight: Radius.circular(1000)),
          child: AppBar(
            backgroundColor: Colors.indigo,
            elevation: 8,
            iconTheme: const IconThemeData(color: Colors.white, size: 30),
            title: const Text("Exam Result", style: TextStyle(color: Colors.white)),
            centerTitle: true,
          ),
        ),
      ),




      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance.collection('exam_attempts')
            .doc("${examId}_${FirebaseAuth.instance.currentUser!.uid}")
            .get(),
        builder: (context, attemptSnap) {
          if (!attemptSnap.hasData || attemptSnap.data == null || attemptSnap.data!.data() == null) {
            return const Center(child: Text("❌ No result found"));
          }

          var attemptData = attemptSnap.data!.data() as Map<String, dynamic>;
          Map answers = attemptData['answers'] ?? {};

          return FutureBuilder<DocumentSnapshot>(
            future: FirebaseFirestore.instance.collection('exams').doc(examId).get(),
            builder: (context, examSnap) {
              if (!examSnap.hasData || examSnap.data == null || examSnap.data!.data() == null) {
                return const Center(child: Text("❌ Exam data not found"));
              }

              var examData = examSnap.data!.data() as Map<String, dynamic>;
              List questions = examData['questions'] ?? [];

              int total = questions.length;
              int correctCount = 0;

              List<Widget> resultWidgets = [];

              for (int i = 0; i < questions.length; i++) {
                var q = questions[i] as Map<String, dynamic>;

                // 🔹 fallback: পুরনো exam এ যদি "answer" থাকে
                String correctAns = q['correctAnswer']?.toString()
                    ?? q['answer']?.toString()
                    ?? "";

                String studentAns = answers[i.toString()] ?? "Not Answered";

                bool isCorrect = (studentAns == correctAns);
                if (isCorrect) correctCount++;

                resultWidgets.add(
                  Card(
                    elevation: 4,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    child: ListTile(
                      title: Text("Q${i + 1}: ${q['question'] ?? ""}"),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Your Answer: $studentAns",
                              style: TextStyle(
                                  color: isCorrect ? Colors.green : Colors.red,
                                  fontWeight: FontWeight.bold)),
                          if (!isCorrect && correctAns.isNotEmpty)
                            Text("Correct Answer: $correctAns",
                                style: const TextStyle(color: Colors.blue)),
                        ],
                      ),
                      trailing: Icon(
                        isCorrect ? Icons.check_circle : Icons.cancel,
                        color: isCorrect ? Colors.green : Colors.red,
                      ),
                    ),
                  ),
                );
              }

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // 🔹 Exam Title দেখাবে, Exam ID না
                  Text("Exam Name: ${examData['title'] ?? 'Untitled Exam'}",
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Text("Submitted At: ${formatDateTime(attemptData['submittedAt'])}",
                      style: const TextStyle(fontSize: 16)),
                  const Divider(),
                  Text("Total Marks: $correctCount / $total",
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.indigo)),
                  const SizedBox(height: 10),
                  ...resultWidgets,
                ],
              );
            },
          );
        },
      ),
    );
  }
}
