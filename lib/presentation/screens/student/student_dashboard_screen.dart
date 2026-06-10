import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:my_campus_app/presentation/screens/attendance/attendance_screen.dart';
import 'package:my_campus_app/presentation/screens/shared/notifications_screen.dart';
// Ensure these three filenames EXACTLY match what you named the files in your folder!
import 'chat_screen.dart';

class StudentDashboardScreen extends StatelessWidget {
  final Function(int)? onTabChange;

  const StudentDashboardScreen({super.key, this.onTabChange});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('users').doc(user?.uid).snapshots(),
        builder: (context, snapshot) {
          
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // --- 1. DEFAULT VALUES ---
          // Start with their Auth Identity name, or fall back to their email prefix
          String defaultName = user?.displayName ?? (user?.email?.split('@')[0] ?? 'Student');
          String displayName = defaultName;
          
          String realUniversityId = 'No ID Found';
          String attendanceRate = '--';
          String nextClassName = 'No classes scheduled';
          String nextClassRoom = '';
          String nextClassTime = '';
          
          // --- 2. LIVE FIREBASE DATA ---
          if (snapshot.hasData && snapshot.data!.exists) {
            var userData = snapshot.data!.data() as Map<String, dynamic>;
            
            // MAGIC FIX: If they set a custom name in the Profile Screen, use it here!
            if (userData.containsKey('name') && userData['name'].toString().trim().isNotEmpty) {
              displayName = userData['name'];
            }

            realUniversityId = userData['universityId'] ?? userData['universityCode'] ?? 'Unknown ID';
            if (userData.containsKey('attendance')) attendanceRate = '${userData['attendance']}%'; 
            if (userData.containsKey('nextClass')) {
              var classData = userData['nextClass'] as Map<String, dynamic>;
              nextClassName = classData['name'] ?? 'No classes scheduled';
              nextClassRoom = classData['room'] != null ? '- Room ${classData['room']}' : '';
              nextClassTime = classData['time'] != null ? 'Starts at ${classData['time']}' : '';
            }
          }

          return SingleChildScrollView(
            child: Column(
              children: [
                // --- HEADER ---
                Container(
                  padding: const EdgeInsets.only(top: 60, left: 24, right: 24, bottom: 40),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Colors.blue.shade600, Colors.blue.shade400],
                    ),
                    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // The UI now uses the live displayName variable!
                      Text('Hello, $displayName', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white)),
                      const SizedBox(height: 4),
                      Text('Student ID: $realUniversityId', style: TextStyle(fontSize: 16, color: Colors.white.withOpacity(0.9))),
                      const SizedBox(height: 24),
                      
                      // --- LIVE ATTENDANCE CARD ---
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white.withOpacity(0.2)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Attendance Rate', style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 14)),
                                const SizedBox(height: 8),
                                Text(
                                  attendanceRate,
                                  style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            Container(
                              width: 60, height: 60,
                              decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                              child: const Icon(Icons.trending_up, color: Colors.white, size: 32),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // --- MAIN CONTENT ---
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // --- LIVE NEXT CLASS CARD ---
                      Transform.translate(
                        offset: const Offset(0, -20),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 48, height: 48,
                                decoration: BoxDecoration(color: Colors.blue.shade50, shape: BoxShape.circle),
                                child: Icon(Icons.access_time, color: Colors.blue.shade700),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Next Class', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                                    Text(
                                      '$nextClassName $nextClassRoom',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (nextClassTime.isNotEmpty)
                                      Text(nextClassTime, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const Text('Quick Actions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),

                      GridView.count(
                        crossAxisCount: 3,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                        childAspectRatio: 0.85,
                        children: [
                          _buildActionCard(context, 'Attendance', Icons.assignment_turned_in, Colors.blue),
                          _buildActionCard(context, 'Schedule', Icons.calendar_month, Colors.purple),
                          _buildActionCard(context, 'Notifications', Icons.notifications, Colors.pink),
                          _buildActionCard(context, 'Chat', Icons.chat_bubble_outline, Colors.green),
                          _buildActionCard(context, 'Campus Map', Icons.map_outlined, Colors.orange),
                          _buildActionCard(context, 'Courses', Icons.menu_book_outlined, Colors.indigo),
                        ],
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
      ),
    );
  }

  Widget _buildActionCard(BuildContext context, String title, IconData icon, MaterialColor color) {
    return GestureDetector(
      onTap: () {
        // --- NEW FULL-SCREEN POPUPS ---
        if (title == 'Chat') {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const ChatScreen()));
          return; 
        }
        if (title == 'Notifications') {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const NotificationsScreen()));
          return; 
        }
        if (title == 'Attendance') {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const AttendanceScreen()));
          return; 
        }

        // --- NAVBAR TAB SWITCHING ---
        if (title == 'Courses') {
          onTabChange?.call(1);
        } else if (title == 'Schedule') onTabChange?.call(2); 
        else if (title == 'Campus Map') onTabChange?.call(3); 
        else if (title == 'Profile' || title == 'Settings') onTabChange?.call(4); 
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(color: color.shade50, borderRadius: BorderRadius.circular(16)),
              child: Icon(icon, color: color.shade500),
            ),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}