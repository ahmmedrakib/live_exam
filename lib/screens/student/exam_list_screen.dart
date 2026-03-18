import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'attempt_exam_screen.dart';
import 'result_screen.dart';

class ExamListScreen extends StatelessWidget {
  const ExamListScreen({super.key});

  Future<bool> hasAttemptedExam(String examId) async {
    var doc = await FirebaseFirestore.instance
        .collection('exam_attempts')
        .doc("${examId}_${FirebaseAuth.instance.currentUser!.uid}")
        .get();
    return doc.exists;
  }

  @override
  Widget build(BuildContext context) {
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
            title: const Text("Available Exams", style: TextStyle(color: Colors.white)),
            centerTitle: true,
          ),
        ),
      ),



      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('exams').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final exams = snapshot.data!.docs;
          if (exams.isEmpty) return const Center(child: Text("⚠️ No exams found"));

          return FutureBuilder<List<Map<String, dynamic>>>(
            future: Future.wait(exams.map((examDoc) async {
              bool attempted = await hasAttemptedExam(examDoc.id);
              return {
                "id": examDoc.id,
                "data": examDoc.data() as Map<String, dynamic>,
                "attempted": attempted,
              };
            })),
            builder: (context, futureSnap) {
              if (!futureSnap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              var examList = futureSnap.data!;
              var ongoingExams = examList.where((e) => !e["attempted"]).toList();
              var completedExams = examList.where((e) => e["attempted"]).toList();

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text("Ongoing Exams",
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.indigo)),
                  const SizedBox(height: 20),
                  ...ongoingExams.map((exam) {
                    var examData = exam["data"];
                    return Card(
                      elevation: 6,
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      child: ListTile(
                        title: Text(examData['title'] ?? "Untitled Exam",
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                        trailing: ElevatedButton.icon(
                          icon: const Icon(Icons.play_arrow),
                          label: const Text("Attempt"),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => AttemptExamScreen(examId: exam["id"])),
                            );
                          },
                        ),
                      ),
                    );
                  }).toList(),

                  const SizedBox(height: 20),
                  const Text("Completed Exams",
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green,)),
                  const SizedBox(height: 20),
                  ...completedExams.map((exam) {
                    var examData = exam["data"];
                    return FutureBuilder<DocumentSnapshot>(
                      future: FirebaseFirestore.instance
                          .collection('exam_attempts')
                          .doc("${exam["id"]}_${FirebaseAuth.instance.currentUser!.uid}")
                          .get(),
                      builder: (context, attemptSnap) {
                        if (!attemptSnap.hasData || attemptSnap.data == null || attemptSnap.data!.data() == null) {
                          return Card(
                            elevation: 6,
                            margin: const EdgeInsets.symmetric(vertical: 8),
                            child: ListTile(
                              title: Text(examData['title'] ?? "Untitled Exam",
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                              subtitle: const Text("Result not found"),
                              trailing: ElevatedButton.icon(
                                icon: const Icon(Icons.visibility),
                                label: const Text("View Result"),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => ResultScreen(examId: exam["id"])),
                                  );
                                },
                              ),
                            ),
                          );
                        }

                        var attemptData = attemptSnap.data!.data() as Map<String, dynamic>;
                        Map answers = attemptData['answers'] ?? {};
                        List questions = examData['questions'] ?? [];

                        int total = questions.length;
                        int correctCount = 0;

                        for (int i = 0; i < questions.length; i++) {
                          var q = questions[i] as Map<String, dynamic>;
                          String correctAns = q['correctAnswer']?.toString()
                              ?? q['answer']?.toString()
                              ?? "";
                          String studentAns = answers[i.toString()] ?? "";
                          if (studentAns == correctAns) correctCount++;
                        }

                        return Card(
                          elevation: 6,
                          margin: const EdgeInsets.symmetric(vertical: 8),
                          child: ListTile(
                            title: Text(examData['title'] ?? "Untitled Exam",
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                            subtitle: Text("Marks: $correctCount / $total"),
                            trailing: ElevatedButton.icon(
                              icon: const Icon(Icons.visibility),
                              label: const Text("View Result"),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => ResultScreen(examId: exam["id"])),
                                );
                              },
                            ),
                          ),
                        );
                      },
                    );
                  }).toList(),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
