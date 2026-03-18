import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import 'result_screen.dart';

class AttemptExamScreen extends StatefulWidget {
  final String examId;
  const AttemptExamScreen({super.key, required this.examId});

  @override
  State<AttemptExamScreen> createState() => _AttemptExamScreenState();
}

class _AttemptExamScreenState extends State<AttemptExamScreen> {
  Map<String, String> selectedAnswers = {};
  Timer? _timer;
  Duration _remaining = Duration.zero;
  List _questions = [];

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> submitAnswers(List questions) async {
    try {
      await FirebaseFirestore.instance.collection('exam_attempts')
          .doc("${widget.examId}_${FirebaseAuth.instance.currentUser!.uid}")
          .set({
        "examId": widget.examId,
        "studentId": FirebaseAuth.instance.currentUser!.uid,
        "answers": selectedAnswers,
        "submittedAt": DateTime.now(),
      });

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => ResultScreen(examId: widget.examId)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("❌ Submit failed: $e")),
        );
      }
    }
  }

  void startTimer(Duration duration) {
    _remaining = duration;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_remaining.inSeconds > 0) {
          _remaining -= const Duration(seconds: 1);
        } else {
          timer.cancel();
          submitAnswers(_questions); // auto submit
        }
      });
    });
  }

  String formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    final h = twoDigits(d.inHours);
    final m = twoDigits(d.inMinutes.remainder(60));
    final s = twoDigits(d.inSeconds.remainder(60));
    return "$h:$m:$s";
  }

  Future<bool> hasAttemptedExam() async {
    var doc = await FirebaseFirestore.instance
        .collection('exam_attempts')
        .doc("${widget.examId}_${FirebaseAuth.instance.currentUser!.uid}")
        .get();
    return doc.exists;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: hasAttemptedExam(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.data == true) {
          // 🔹 Already attempted → show result
          return ResultScreen(examId: widget.examId);
        }

        // 🔹 Not attempted yet → show exam screen
        return Scaffold(
          backgroundColor: Colors.indigo.shade50,
          appBar: AppBar(
            backgroundColor: Colors.indigo,
            title: Text(
              _remaining.inSeconds > 0
                  ? "Time Left: ${formatDuration(_remaining)}"
                  : "Exam Ended",
              style: const TextStyle(color: Colors.white),
            ),
            centerTitle: true,
          ),
          body: StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance.collection('exams')
                .doc(widget.examId).snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData || snapshot.data == null || snapshot.data!.data() == null) {
                return const Center(child: Text("❌ No exam data found"));
              }

              var examData = snapshot.data!.data() as Map<String, dynamic>;
              _questions = examData['questions'] ?? [];

              if (_remaining == Duration.zero && examData['durationMinutes'] != null) {
                startTimer(Duration(minutes: examData['durationMinutes']));
              }

              if (_questions.isEmpty) {
                return const Center(child: Text("⚠️ No questions available"));
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _questions.length,
                itemBuilder: (context, index) {
                  var q = _questions[index] as Map<String, dynamic>;
                  List options = q['options'] ?? [];

                  return Card(
                    elevation: 6,
                    margin: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Q${index + 1}: ${q['question'] ?? ""}",
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  color: Colors.indigo)),
                          const Divider(thickness: 1, color: Colors.indigoAccent),
                          const SizedBox(height: 10),
                          ...options.map((opt) {
                            return RadioListTile<String>(
                              title: Text(opt.toString(),
                                  style: const TextStyle(fontSize: 16)),
                              value: opt.toString(),
                              groupValue: selectedAnswers[index.toString()],
                              activeColor: Colors.indigo,
                              onChanged: (val) {
                                setState(() {
                                  selectedAnswers[index.toString()] = val!;
                                });
                              },
                            );
                          }).toList(),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
          floatingActionButton: _remaining.inSeconds > 0
              ? FloatingActionButton.extended(
            onPressed: () async {
              await submitAnswers(_questions);
            },
            icon: const Icon(Icons.send),
            label: const Text("Submit Exam"),
            backgroundColor: Colors.indigo,
          )
              : null,
        );
      },
    );
  }
}
