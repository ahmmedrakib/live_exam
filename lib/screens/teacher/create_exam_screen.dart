import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CreateExamScreen extends StatefulWidget {
  const CreateExamScreen({super.key});

  @override
  State<CreateExamScreen> createState() => _CreateExamScreenState();
}

class _CreateExamScreenState extends State<CreateExamScreen> {
  final _titleController = TextEditingController();
  final List<Map<String, dynamic>> _questions = [];

  final _questionController = TextEditingController();
  final _optionController = TextEditingController();
  final List<String> _options = [];
  String? _answer;

  // 🔹 Option Add
  void _addOption() {
    if (_optionController.text.isNotEmpty) {
      setState(() {
        _options.add(_optionController.text.trim());
        _optionController.clear();
      });
    }
  }

  // 🔹 Option Delete
  void _deleteOption(int index) {
    setState(() {
      String removed = _options[index];
      _options.removeAt(index);
      if (_answer == removed) {
        _answer = null;
      }
    });
  }

  // 🔹 Question Add
  void _addQuestion() {
    if (_questionController.text.isNotEmpty &&
        _options.isNotEmpty &&
        _answer != null) {
      setState(() {
        _questions.add({
          "question": _questionController.text.trim(),
          "options": List<String>.from(_options),
          "correctAnswer": _answer,   // ✅ এখানে field নাম ঠিক করা হয়েছে
        });
        _questionController.clear();
        _options.clear();
        _answer = null;
      });
    }
  }

  // 🔹 Question Delete
  void _deleteQuestion(int index) {
    setState(() {
      _questions.removeAt(index);
    });
  }

  // 🔹 Save Exam
  Future<void> _saveExam() async {
    if (_questions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please add at least one question")),
      );
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    await FirebaseFirestore.instance.collection('exams').add({
      "title": _titleController.text.trim(),
      "createdBy": user!.uid,
      "questions": _questions,
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("✅ Exam created successfully!")),
    );
    Navigator.pop(context);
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
            title: const Text("Create Exam", style: TextStyle(color: Colors.white)),
            centerTitle: true,
          ),
        ),
      ),






      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // 🔹 Exam Title + Question Input
            Card(
              elevation: 8,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextField(
                      controller: _titleController,
                      decoration: const InputDecoration(labelText: "Exam Title"),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: _questionController,
                      decoration: const InputDecoration(labelText: "Question"),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _optionController,
                            decoration: const InputDecoration(labelText: "Option"),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton(
                          onPressed: _addOption,
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                          child: const Text("Add"),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // 🔹 Option List with Delete
                    Wrap(
                      spacing: 8,
                      children: _options.asMap().entries.map((entry) {
                        int index = entry.key;
                        String opt = entry.value;
                        return InputChip(
                          label: Text(opt),
                          selected: _answer == opt,
                          selectedColor: Colors.indigo.shade200,
                          onSelected: (_) => setState(() => _answer = opt),
                          onDeleted: () => _deleteOption(index),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: _addQuestion,
                      icon: const Icon(Icons.add),
                      label: const Text("Add Question"),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // 🔹 Question List with Delete
            Column(
              children: _questions.asMap().entries.map((entry) {
                int index = entry.key;
                var q = entry.value;
                return Card(
                  elevation: 4,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: ListTile(
                    title: Text("Q: ${q['question']}"),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ...q['options'].map<Widget>((opt) => Text("• $opt")).toList(),
                        Text("Correct Answer: ${q['correctAnswer']}",
                            style: const TextStyle(color: Colors.green)),
                      ],
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _deleteQuestion(index),
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _saveExam,
              icon: const Icon(Icons.save),
              label: const Text("Save Exam"),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
            ),
          ],
        ),
      ),
    );
  }
}
