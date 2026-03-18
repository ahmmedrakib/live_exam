import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'exam_list_screen.dart';
import 'schedule_screen.dart';
import 'student_results_screen.dart';
import 'student_profile_screen.dart';
import '../login_screen.dart';

class StudentDashboardScreen extends StatefulWidget {
  const StudentDashboardScreen({super.key});

  @override
  State<StudentDashboardScreen> createState() => _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen> {
  final User? user = FirebaseAuth.instance.currentUser;
  int _selectedIndex = 0;
  late final List<Widget> _screens;

  String studentName = "";
  int studentRoll = 0;
  String profilePic = "";

  @override
  void initState() {
    super.initState();
    _fetchStudentInfo();

    _screens = [
      Padding(
        padding: const EdgeInsets.all(16),
        child: GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          children: [
            dashboardCard(Icons.play_circle_fill, "Attempt Exam", Colors.green, const ExamListScreen()),
            dashboardCard(Icons.schedule, "Exam Schedule", Colors.orange, const ScheduleScreen()),
            dashboardCard(Icons.bar_chart, "Results", Colors.purple, const StudentResultsScreen()),
          ],
        ),
      ),
    ];
  }

  Future<void> _fetchStudentInfo() async {
    if (user != null) {
      var doc = await FirebaseFirestore.instance.collection('students').doc(user!.uid).get();
      if (doc.exists) {
        var data = doc.data()!;
        setState(() {
          studentName = data['name'] ?? "Unknown";
          studentRoll = data['roll'] ?? 0;
          profilePic = data['profilePic'] ?? ""; // ধরে নিচ্ছি profilePic ফিল্ড আছে
        });
      }
    }
  }

  void _onItemTapped(int index) async {
    if (index == 1) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentProfileScreen()));
    } else if (index == 2) {
      await FirebaseAuth.instance.signOut();
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
    } else {
      setState(() {
        _selectedIndex = index;
      });
    }
  }

  Widget dashboardCard(IconData icon, String title, Color color, Widget screen) {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo)),
          ],
        ),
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
            title: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user!.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData || !snapshot.data!.exists) {
                  return const Text(
                    "Student Dashboard",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  );
                }
                final data = snapshot.data!.data() as Map<String, dynamic>;
                final name = data['name'] ?? "Student";
                final role = data['role'] ?? "student";
                final photoURL = data['photoURL'] ?? "";

                String formatRole(String role) {
                  if (role.isEmpty) return "";
                  return role[0].toUpperCase() + role.substring(1).toLowerCase();
                }

                return Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundImage: photoURL.isNotEmpty ? NetworkImage(photoURL) : null,
                      child: photoURL.isEmpty
                          ? const Icon(Icons.person, color: Colors.white)
                          : null,
                      backgroundColor: Colors.indigoAccent,
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          formatRole(role),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),






      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.indigo,
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.white70,
        onTap: _onItemTapped,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: "Dashboard"),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profile"),
          BottomNavigationBarItem(icon: Icon(Icons.logout), label: "Logout"),
        ],
      ),
    );
  }
}
