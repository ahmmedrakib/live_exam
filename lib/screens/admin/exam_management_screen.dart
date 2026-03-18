import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ExamManagementScreen extends StatelessWidget {
  const ExamManagementScreen({super.key});

  Future<String> _getCreatorName(String uid) async {
    final userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
    if (userDoc.exists) {
      final data = userDoc.data()!;
      return data['name'] ?? "Unknown";
    }
    return "Unknown";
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
            title: const Text("Exam Management", style: TextStyle(color: Colors.white)),
            centerTitle: true,
          ),
        ),
      ),



      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('exams').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          var exams = snapshot.data!.docs;
          if (exams.isEmpty) {
            return const Center(child: Text("No exams available"));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: exams.length,
            itemBuilder: (context, index) {
              var exam = exams[index].data() as Map<String, dynamic>;
              final title = exam['title'] ?? "Untitled Exam";
              final createdBy = exam['createdBy'] ?? "";

              return FutureBuilder<String>(
                future: _getCreatorName(createdBy),
                builder: (context, creatorSnapshot) {
                  final creatorName = creatorSnapshot.data ?? "Loading...";

                  return Card(
                    elevation: 6,
                    margin: const EdgeInsets.only(bottom: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      title: Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.indigo,
                          fontSize: 18,
                        ),
                      ),
                      subtitle: Text(
                        "Created By: $creatorName",
                        style: const TextStyle(color: Colors.black54),
                      ),
                      trailing: PopupMenuButton<String>(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        onSelected: (value) {
                          if (value == "Delete") {
                            FirebaseFirestore.instance.collection('exams').doc(exams[index].id).delete();
                          } else {
                            FirebaseFirestore.instance.collection('exams').doc(exams[index].id).update({'status': value});
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: "approved",
                            child: Row(
                              children: [
                                Icon(Icons.check_circle, color: Colors.green),
                                SizedBox(width: 8),
                                Text("Approve"),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: "rejected",
                            child: Row(
                              children: [
                                Icon(Icons.cancel, color: Colors.red),
                                SizedBox(width: 8),
                                Text("Reject"),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: "Delete",
                            child: Row(
                              children: [
                                Icon(Icons.delete, color: Colors.redAccent),
                                SizedBox(width: 8),
                                Text("Delete Exam"),
                              ],
                            ),
                          ),
                        ],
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
