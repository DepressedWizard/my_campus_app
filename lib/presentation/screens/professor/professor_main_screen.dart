import 'package:flutter/material.dart';

// Import all the screens we just built!
import 'professor_dashboard_screen.dart';
import 'professor_resources_screen.dart';
import 'professor_attendance_screen.dart';
import '../shared/chat_screen.dart';
import 'professor_settings_screen.dart';
import 'Professor_schedule_screen.dart'; 

class ProfessorMainScreen extends StatefulWidget {
  const ProfessorMainScreen({super.key});

  @override
  State<ProfessorMainScreen> createState() => _ProfessorMainScreenState();
}

class _ProfessorMainScreenState extends State<ProfessorMainScreen> {
  int _currentIndex = 0;

  void _switchTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // We moved the list here so the Dashboard can use _switchTab!
    final List<Widget> screens = [
      ProfessorDashboardScreen(onTabChange: _switchTab), // Connected!
      const ProfessorResourcesScreen(),
      const ProfessorAttendanceScreen(),
      const ChatScreen(),
      const ProfessorSettingsScreen(),
      const ProfessorScheduleScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5)),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _switchTab, // Connected!
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: Colors.blue.shade800,
          unselectedItemColor: Colors.grey.shade400,
          selectedFontSize: 12,
          unselectedFontSize: 12,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4), child: Icon(Icons.dashboard_rounded)), label: 'Home'),
            BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4), child: Icon(Icons.folder_copy_rounded)), label: 'Resources'),
            BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4), child: Icon(Icons.how_to_reg_rounded)), label: 'Attendance'),
            BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4), child: Icon(Icons.chat_bubble_rounded)), label: 'Messages'),
            BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4), child: Icon(Icons.person_rounded)), label: 'Profile'),
          ],
        ),
      ),
    );
  }
}