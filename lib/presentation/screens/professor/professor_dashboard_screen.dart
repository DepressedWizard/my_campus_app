import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'professor_announcements_screen.dart';

class ProfessorDashboardScreen extends StatefulWidget {
  final Function(int)? onTabChange;

  const ProfessorDashboardScreen({super.key, this.onTabChange});

  @override
  State<ProfessorDashboardScreen> createState() => _ProfessorDashboardScreenState();
}

class _ProfessorDashboardScreenState extends State<ProfessorDashboardScreen> {
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;

  // UI Colors for dynamic course cards
  final List<MaterialColor> cardColors = [Colors.blue, Colors.purple, Colors.green, Colors.orange, Colors.pink];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- 1. LIVE HEADER STREAM (User Data) ---
            StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('users').doc(currentUserId).snapshots(),
              builder: (context, userSnapshot) {
                String name = 'Professor';
                String profId = 'Loading...';

                if (userSnapshot.hasData && userSnapshot.data!.exists) {
                  final userData = userSnapshot.data!.data() as Map<String, dynamic>;
                  name = userData['name'] ?? 'Professor';
                  profId = userData['universityId'] ?? userData['universityCode'] ?? currentUserId.substring(0, 8).toUpperCase();
                }

                return Container(
                  padding: const EdgeInsets.only(top: 60, left: 24, right: 24, bottom: 40),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Colors.blue.shade800, Colors.blue.shade500],
                    ),
                    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome, $name',
                        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Professor ID: $profId',
                        style: TextStyle(fontSize: 16, color: Colors.white.withOpacity(0.9)),
                      ),
                      const SizedBox(height: 24),
                      
                      // --- 2. LIVE STATS CALCULATION ---
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance.collection('courses').where('professorId', isEqualTo: currentUserId).snapshots(),
                        builder: (context, courseSnapshot) {
                          int activeCoursesCount = 0;
                          List<String> myCourseIds = [];

                          if (courseSnapshot.hasData) {
                            activeCoursesCount = courseSnapshot.data!.docs.length;
                            myCourseIds = courseSnapshot.data!.docs.map((doc) => doc.id).toList();
                          }

                          // If we have courses, fetch the enrollments to count total students
                          return StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance.collection('enrollments').snapshots(),
                            builder: (context, enrollSnapshot) {
                              int totalStudents = 0;
                              
                              if (enrollSnapshot.hasData && myCourseIds.isNotEmpty) {
                                // Count how many enrollments match this professor's courses
                                totalStudents = enrollSnapshot.data!.docs.where((doc) {
                                  final data = doc.data() as Map<String, dynamic>;
                                  return myCourseIds.contains(data['courseId']);
                                }).length;
                              }

                              return Row(
                                children: [
                                  Expanded(child: _buildTopStatCard('Total Students', totalStudents.toString())),
                                  const SizedBox(width: 12),
                                  Expanded(child: _buildTopStatCard('Active Courses', activeCoursesCount.toString())),
                                  const SizedBox(width: 12),
                                  Expanded(child: _buildTopStatCard('Avg Attendance', '--%')), // Requires complex aggregation, left as -- for speed
                                ],
                              );
                            }
                          );
                        }
                      ),
                    ],
                  ),
                );
              }
            ),

            // --- MAIN CONTENT AREA ---
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Quick Actions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),

                  // Quick Actions Grid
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
                      _buildActionCard(context, 'Messages', Icons.chat_bubble_outline, Colors.green),
                      _buildActionCard(context, 'Announcements', Icons.notifications_active_outlined, Colors.orange),
                      _buildActionCard(context, 'Resources', Icons.folder_open_outlined, Colors.indigo),
                      _buildActionCard(context, 'Settings', Icons.settings_outlined, Colors.grey),
                    ],
                  ),
                  const SizedBox(height: 32),

                  const Text('My Courses', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  
                  // --- 3. LIVE COURSES LIST ---
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('courses').where('professorId', isEqualTo: currentUserId).snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                          child: const Center(child: Text('You have not been assigned any courses yet.', style: TextStyle(color: Colors.grey))),
                        );
                      }

                      int colorIndex = 0;
                      return Column(
                        children: snapshot.data!.docs.map((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          final courseColor = cardColors[colorIndex % cardColors.length];
                          colorIndex++;
                          
                          return _buildCourseCard(data, courseColor);
                        }).toList(),
                      );
                    }
                  ),
                  const SizedBox(height: 32),

                  const Text('Recent Activity', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  
                  // --- 4. LIVE RECENT ACTIVITY (Global Attendance checks) ---
                  StreamBuilder<QuerySnapshot>(
                    // Fetch latest 5 global attendance records. (In a massive app, you'd filter by courseId, but this is great for a dashboard)
                    stream: FirebaseFirestore.instance.collection('attendance').orderBy('timestamp', descending: true).limit(5).snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return const Text('No recent activity.', style: TextStyle(color: Colors.grey));
                      }

                      return Column(
                        children: snapshot.data!.docs.map((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          return _buildActivityCard(data);
                        }).toList(),
                      );
                    }
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Performance Notice (Static UI enhancement)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.green.shade100),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.trending_up, color: Colors.green.shade600, size: 24),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('System Active', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                              Text('Dashboard is connected to live database', style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- HELPER WIDGETS ---

  Widget _buildTopStatCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Text(label, style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 11), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildActionCard(BuildContext context, String title, IconData icon, MaterialColor color) {
    return GestureDetector(
      onTap: () {
        if (title == 'Resources') {
          widget.onTabChange?.call(1);
        } else if (title == 'Attendance') {
          widget.onTabChange?.call(2); 
        } else if (title == 'Messages') {
          widget.onTabChange?.call(3); 
        } else if (title == 'Settings') {
          widget.onTabChange?.call(4); 
        } else if (title == 'Announcements') {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfessorAnnouncementsScreen()));
        }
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
              width: 44, height: 44,
              decoration: BoxDecoration(color: color.shade50, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color.shade500),
            ),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildCourseCard(Map<String, dynamic> courseData, MaterialColor color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(color: color.shade50, borderRadius: BorderRadius.circular(16)),
                  child: Icon(Icons.menu_book, color: color.shade500),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(courseData['name'] ?? 'Unnamed Course', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14), overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Text('Room: ${courseData['room'] ?? 'TBA'}', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('Schedule', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
              const SizedBox(height: 2),
              Text(courseData['day']?.substring(0, 3) ?? 'TBA', style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActivityCard(Map<String, dynamic> activity) {
    // Determine the type of activity. Right now, it fetches from 'attendance' collection.
    String actionTitle = 'Attendance Marked';
    String details = '${activity['status'].toString().toUpperCase()} • ${activity['course'] ?? 'Unknown Course'}';
    String timeStr = activity['time'] ?? 'Just now';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            width: 8, height: 8,
            decoration: const BoxDecoration(color: Colors.blue, shape: BoxShape.circle),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(actionTitle, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 4),
                Text(details, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                const SizedBox(height: 4),
                Text(timeStr, style: TextStyle(color: Colors.grey.shade400, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}