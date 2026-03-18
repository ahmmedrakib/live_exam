import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MonitorExamScreen extends StatelessWidget {
  const MonitorExamScreen({super.key});

  Future<void> _deleteExam(String examId, BuildContext context) async {
    await FirebaseFirestore.instance.collection('exams').doc(examId).delete();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Exam deleted successfully")),
    );
  }

  Future<void> _updateQuestions(String examId, List questions, BuildContext context) async {
    await FirebaseFirestore.instance.collection('exams').doc(examId).update({
      'questions': questions,
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Questions updated successfully")),
    );
  }

  void _showEditDialog(BuildContext context, String examId, List questions, int index) {
    final qController = TextEditingController(text: questions[index]['question']);
    final optControllers = (questions[index]['options'] as List).map((opt) => TextEditingController(text: opt)).toList();
    final ansController = TextEditingController(text: questions[index]['answer']);

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Edit Question"),
        content: SingleChildScrollView(
          child: Column(
            children: [
              TextField(controller: qController, decoration: const InputDecoration(labelText: "Question")),
              ...optControllers.asMap().entries.map((entry) {
                return TextField(
                  controller: entry.value,
                  decoration: InputDecoration(labelText: "Option ${entry.key + 1}"),
                );
              }),
              TextField(controller: ansController, decoration: const InputDecoration(labelText: "Answer")),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              questions[index]['question'] = qController.text;
              questions[index]['options'] = optControllers.map((c) => c.text).toList();
              questions[index]['answer'] = ansController.text;
              _updateQuestions(examId, questions, context);
              Navigator.pop(context);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  void _showAddDialog(BuildContext context, String examId, List questions) {
    final qController = TextEditingController();
    final optControllers = List.generate(4, (_) => TextEditingController());
    final ansController = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Add Question"),
        content: SingleChildScrollView(
          child: Column(
            children: [
              TextField(controller: qController, decoration: const InputDecoration(labelText: "Question")),
              ...optControllers.asMap().entries.map((entry) {
                return TextField(
                  controller: entry.value,
                  decoration: InputDecoration(labelText: "Option ${entry.key + 1}"),
                );
              }),
              TextField(controller: ansController, decoration: const InputDecoration(labelText: "Answer")),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              questions.add({
                'question': qController.text,
                'options': optControllers.map((c) => c.text).toList(),
                'answer': ansController.text,
              });
              _updateQuestions(examId, questions, context);
              Navigator.pop(context);
            },
            child: const Text("Add"),
          ),
        ],
      ),
    );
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
            title: const Text("Monitor Exams", style: TextStyle(color: Colors.white)),
            centerTitle: true,
          ),
        ),
      ),





      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('exams').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text("No exams created yet"));

          final exams = snapshot.data!.docs;

          return ListView.builder(
            itemCount: exams.length,
            itemBuilder: (context, index) {
              final examDoc = exams[index];
              final exam = examDoc.data() as Map<String, dynamic>;
              final title = exam['title'] ?? "Untitled Exam";

              final startTime = exam['startTime'] != null ? (exam['startTime'] as Timestamp).toDate() : null;
              final endTime = exam['endTime'] != null ? (exam['endTime'] as Timestamp).toDate() : null;

              final questions = exam['questions'] != null ? List<Map<String, dynamic>>.from(exam['questions']) : [];

              return Card(
                margin: const EdgeInsets.all(12),
                child: ExpansionTile(
                  title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (startTime != null) Text("Start: $startTime", style: const TextStyle(color: Colors.blue)),
                      if (endTime != null) Text("End: $endTime", style: const TextStyle(color: Colors.red)),
                      if (startTime == null && endTime == null) const Text("No schedule set"),
                    ],
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _deleteExam(examDoc.id, context),
                  ),
                  children: [
                    ...questions.asMap().entries.map((entry) {
                      int qIndex = entry.key;
                      var q = entry.value;
                      return Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text("Q: ${q['question']}", style: const TextStyle(fontWeight: FontWeight.bold)),
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit, color: Colors.orange),
                                      onPressed: () => _showEditDialog(context, examDoc.id, questions, qIndex),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete, color: Colors.red),
                                      onPressed: () {
                                        questions.removeAt(qIndex);
                                        _updateQuestions(examDoc.id, questions, context);
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            ...q['options'].map<Widget>((opt) => Text("• $opt")).toList(),
                            Text("Answer: ${q['answer']}", style: const TextStyle(color: Colors.green)),
                          ],
                        ),
                      );
                    }),


                    ElevatedButton.icon(
                      icon: const Icon(Icons.add, color: Colors.white),
                      label: const Text("Add New Question",style: TextStyle(color: Colors.black87,fontWeight: FontWeight.bold),),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                      ),
                      onPressed: () => _showAddDialog(
                          context, examDoc.id, questions),
                    ),

                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
