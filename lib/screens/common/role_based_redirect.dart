import 'package:flutter/material.dart';
import '../admin/admin_dashboard_screen.dart';
import '../teacher/dashboard_screen.dart';
import '../student/student_dashboard_screen.dart';

class RoleBasedRedirect extends StatelessWidget {
  final String role;
  const RoleBasedRedirect({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    if (role == "admin") {
      return const AdminDashboardScreen();
    } else if (role == "teacher") {
      return const TeacherDashboardScreen();
    } else {
      return const StudentDashboardScreen();
    }
  }
}
