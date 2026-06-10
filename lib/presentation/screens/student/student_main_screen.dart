import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart'; // 1. Added Firebase Auth engine
import '../shared/login_screen.dart'; // 2. Import your login screen so we can route back

// Your perfectly named files!
import 'student_dashboard_screen.dart'; 
import 'courses_screen.dart';           
import 'schedule_screen.dart';
import '../shared/map_screen.dart'; 
import 'profile_screen.dart';

class StudentMainScreen extends StatefulWidget {
  const StudentMainScreen({super.key});

  @override
  State<StudentMainScreen> createState() => _StudentMainScreenState();
}

class _StudentMainScreenState extends State<StudentMainScreen> {
  int _currentIndex = 0;

  // --- THE FIREBASE LOGOUT ENGINE ---
  Future<void> _logout(BuildContext context) async {
    // 1. Tell Firebase to kill the session
    await FirebaseAuth.instance.signOut();
    
    if (!context.mounted) return;

    // 2. Route the user completely back to the Login Screen
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  // The engine that switches the tabs without reloading the page
  void _switchTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // The list of screens to show
    final List<Widget> screens = [
      StudentDashboardScreen(onTabChange: _switchTab), // Tab 0: Home
      const CoursesScreen(),                           // Tab 1: Courses
      const ScheduleScreen(),                          // Tab 2: Schedule
      const MapScreen(),                               // Tab 3: Map
      const ProfileScreen(),                           // Tab 4: Profile
    ];

    // --- ADDED POPSCOPE HERE TO FIX THE BLACK SCREEN CRASH ---
    return PopScope(
      // 1. Only allow the app to actually close if we are on the Home tab (0)
      canPop: _currentIndex == 0, 
      
      // 2. Intercept the back button press
      onPopInvoked: (didPop) {
        // If it successfully closed the app (because we were on Home), do nothing.
        if (didPop) {
          return; 
        }
        
        // If it blocked the close (because we were on Courses/Map), switch back to Home!
        if (_currentIndex != 0) {
          _switchTab(0);
        }
      },
      // ---------------------------------------------------------
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Campusapp'),
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
          elevation: 0,
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () => _logout(context),
              tooltip: 'Log Out',
            ),
          ],
        ),
        body: IndexedStack(
          index: _currentIndex,
          children: screens,
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: _switchTab, // Clicking the bottom bar triggers the engine
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.white,
            selectedItemColor: Colors.blue.shade800,
            unselectedItemColor: Colors.grey.shade400,
            selectedFontSize: 12,
            unselectedFontSize: 12,
            elevation: 0,
            items: const [
              BottomNavigationBarItem(
                icon: Padding(padding: EdgeInsets.only(bottom: 4), child: Icon(Icons.dashboard_rounded)),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Padding(padding: EdgeInsets.only(bottom: 4), child: Icon(Icons.menu_book_rounded)),
                label: 'Courses',
              ),
              BottomNavigationBarItem(
                icon: Padding(padding: EdgeInsets.only(bottom: 4), child: Icon(Icons.calendar_month_rounded)),
                label: 'Schedule',
              ),
              BottomNavigationBarItem(
                icon: Padding(padding: EdgeInsets.only(bottom: 4), child: Icon(Icons.map_rounded)),
                label: 'Map',
              ),
              BottomNavigationBarItem(
                icon: Padding(padding: EdgeInsets.only(bottom: 4), child: Icon(Icons.person_rounded)),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}