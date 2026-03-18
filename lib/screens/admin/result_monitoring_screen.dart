import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';

class ResultMonitoringScreen extends StatelessWidget {
  const ResultMonitoringScreen({super.key});

  Future<Map<String, dynamic>> calculateExamStats(String examId) async {
    var examDoc = await FirebaseFirestore.instance.collection('exams').doc(examId).get();
    if (!examDoc.exists) return {};

    var examData = examDoc.data()!;
    List questions = examData['questions'] ?? [];

    var attemptsSnap = await FirebaseFirestore.instance
        .collection('exam_attempts')
        .where('examId', isEqualTo: examId)
        .get();

    int totalStudents = attemptsSnap.docs.length;
    int highest = 0;
    int lowest = questions.length;
    int sum = 0;

    List<Map<String, dynamic>> studentMarks = [];

    for (var doc in attemptsSnap.docs) {
      var data = doc.data();
      Map answers = data['answers'] ?? {};
      int correctCount = 0;

      for (int i = 0; i < questions.length; i++) {
        var q = questions[i] as Map<String, dynamic>;
        String correctAns = q['correctAnswer']?.toString() ?? q['answer']?.toString() ?? "";
        String studentAns = answers[i.toString()] ?? "";
        if (studentAns == correctAns) correctCount++;
      }

      highest = correctCount > highest ? correctCount : highest;
      lowest = correctCount < lowest ? correctCount : lowest;
      sum += correctCount;

      // 🔹 Student name এবং roll আনতে students কালেকশন থেকে query
      var studentDoc = await FirebaseFirestore.instance
          .collection('students')
          .doc(data['studentId'])
          .get();

      String studentName = "Unknown";
      int studentNumber = 0;

      if (studentDoc.exists) {
        var sData = studentDoc.data()!;
        studentName = sData['name'] ?? "Unknown";
        studentNumber = sData['roll'] ?? 0;
      }

      studentMarks.add({
        "studentId": studentNumber,   // শুধু সংখ্যা আকারে দেখাবে
        "studentName": studentName,
        "marks": correctCount,
        "total": questions.length,
      });
    }

    double average = totalStudents > 0 ? sum / totalStudents : 0;

    return {
      "examTitle": examData['title'] ?? examId,
      "totalStudents": totalStudents,
      "highest": highest,
      "lowest": lowest,
      "average": average,
      "studentMarks": studentMarks,
    };
  }

  void exportToPdf(BuildContext context, Map<String, dynamic> stats) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        build: (pw.Context ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text("Exam Report: ${stats['examTitle']}",
                style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 10),
            pw.Text("Total Students: ${stats['totalStudents']}"),
            pw.Text("Highest Marks: ${stats['highest']}"),
            pw.Text("Lowest Marks: ${stats['lowest']}"),
            pw.Text("Average Marks: ${stats['average'].toStringAsFixed(2)}"),
            pw.SizedBox(height: 20),

            pw.Text("Student Marks:", style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 10),

            // 🔹 টেবিল আকারে student wise marks (Name + Number + Marks + Total)
            pw.Table(
              border: pw.TableBorder.all(),
              columnWidths: {
                0: const pw.FlexColumnWidth(2),
                1: const pw.FlexColumnWidth(1),
                2: const pw.FlexColumnWidth(1),
                3: const pw.FlexColumnWidth(1),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text("Student Name", style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text("Student No.", style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text("Marks", style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text("Total", style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    ),
                  ],
                ),
                ...stats['studentMarks'].map<pw.TableRow>((s) => pw.TableRow(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(s['studentName']),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(s['studentId'].toString()), // শুধু সংখ্যা দেখাবে
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(s['marks'].toString()),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(s['total'].toString()),
                    ),
                  ],
                )),
              ],
            ),
            pw.SizedBox(height: 20),
            pw.Text("Generated by Live Exam System", style: pw.TextStyle(fontSize: 12, color: PdfColors.grey)),
          ],
        ),
      ),
    );

    await Printing.layoutPdf(onLayout: (format) => pdf.save());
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
            title: const Text("Result Monitoring", style: TextStyle(color: Colors.white)),
            centerTitle: true,
            ),
          ),
        ),


      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('exams').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          var exams = snapshot.data!.docs;
          if (exams.isEmpty) return const Center(child: Text("⚠️ No exams found"));

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: exams.length,
            itemBuilder: (context, index) {
              var examDoc = exams[index];
              var examId = examDoc.id;

              return FutureBuilder<Map<String, dynamic>>(
                future: calculateExamStats(examId),
                builder: (context, statsSnap) {
                  if (!statsSnap.hasData) {
                    return const Card(child: ListTile(title: Text("Loading...")));
                  }
                  var stats = statsSnap.data!;

                  return Card(
                    elevation: 6,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    child: ListTile(
                      title: Text(stats['examTitle'], style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(
                          "Students: ${stats['totalStudents']} | Highest: ${stats['highest']} | Lowest: ${stats['lowest']} | Avg: ${stats['average'].toStringAsFixed(2)}"
                      ),
                      trailing: ElevatedButton.icon(
                        icon: const Icon(Icons.picture_as_pdf),
                        label: const Text("Export PDF"),
                        onPressed: () => exportToPdf(context, stats),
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
