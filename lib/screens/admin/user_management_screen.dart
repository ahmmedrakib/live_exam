import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserManagementScreen extends StatelessWidget {
  const UserManagementScreen({super.key});

  Widget _buildUserList(String role, Color color) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: role)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        var users = snapshot.data!.docs;
        if (users.isEmpty) {
          return Center(child: Text("No $role found"));
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: users.length,
          itemBuilder: (context, index) {
            var user = users[index].data() as Map<String, dynamic>;
            String name = user['name'] ?? "No Name";
            String email = user['email'] ?? "No Email";
            String photoURL = user['photoURL'] ?? "";

            return Card(
              elevation: 4,
              margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  radius: 25,
                  backgroundImage: photoURL.isNotEmpty ? NetworkImage(photoURL) : null,
                  child: photoURL.isEmpty
                      ? const Icon(Icons.person, color: Colors.white)
                      : null,
                  backgroundColor: color,
                ),
                title: Text(
                  name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(email),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == "Delete") {
                      FirebaseFirestore.instance
                          .collection('users')
                          .doc(users[index].id)
                          .delete();
                    } else {
                      FirebaseFirestore.instance
                          .collection('users')
                          .doc(users[index].id)
                          .update({'role': value});
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: "teacher", child: Text("Make Teacher")),
                    const PopupMenuItem(value: "student", child: Text("Make Student")),
                    const PopupMenuItem(value: "admin", child: Text("Make Admin")),
                    const PopupMenuItem(value: "Delete", child: Text("Delete User")),
                  ],
                ),
              ),
            );
          },
        );
      },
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
            centerTitle: true,
            iconTheme: const IconThemeData(color: Colors.white, size: 28), // 🔹 Back icon white
            title: const Text(
              "User Management",
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 10),
            const Text("Admins", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            _buildUserList("admin", Colors.redAccent),
            const SizedBox(height: 20),
            const Text("Teachers", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            _buildUserList("teacher", Colors.green),
            const SizedBox(height: 20),
            const Text("Students", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            _buildUserList("student", Colors.blue),
          ],
        ),
      ),
    );
  }
}
