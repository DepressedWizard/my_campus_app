import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:my_campus_app/presentation/screens/admin/admin_main_screen.dart';
import 'package:my_campus_app/presentation/screens/professor/professor_dashboard_screen.dart';
import 'presentation/screens/student/student_main_screen.dart';

class AuthGatekeeper extends StatelessWidget {
  const AuthGatekeeper({super.key});

  @override
  Widget build(BuildContext context) {
    // We already know they are logged in because main.dart checked!
    final user = FirebaseAuth.instance.currentUser!;

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(user.uid).get(),
      builder: (context, userSnapshot) {
        
        if (userSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Colors.blue),
                  SizedBox(height: 16),
                  Text('Verifying security clearance...', style: TextStyle(color: Colors.grey)),
                ],
              ),
            ),
          );
        }

        if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
          FirebaseAuth.instance.signOut();
          return const Scaffold(body: Center(child: Text('User profile not found. Please contact IT.')));
        }

        // Extract the role and route them!
        final userData = userSnapshot.data!.data() as Map<String, dynamic>;
        final String role = (userData['role'] ?? 'student').toString().toLowerCase();

     if (role == 'admin') {
          return const AdminMainScreen(); // CORRECT! Loads the nav bar and dashboard!
        } else if (role == 'professor') {
          return const ProfessorDashboardScreen();
        } else {
          return const StudentMainScreen();
        }
      },
    );
  }
}