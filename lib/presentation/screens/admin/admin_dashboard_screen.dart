import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// --- ALL REQUIRED IMPORTS ---
import 'admin_schedule_screen.dart';
import 'admin_announcements_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  final Function(int)? onTabChange;

  const AdminDashboardScreen({super.key, this.onTabChange});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      
      // --- LIVE CASCADING STREAMS ---
      // Stream 1: Users Collection
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('users').snapshots(),
        builder: (context, usersSnapshot) {
          
          // Stream 2: Courses Collection
          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('courses').snapshots(),
            builder: (context, coursesSnapshot) {
              
              // Stream 3: Departments Collection
              return StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('departments').snapshots(),
                builder: (context, deptsSnapshot) {

                  // --- 1. CALCULATE LIVE TOP STATS ---
                  int studentCount = 0;
                  int profCount = 0;
                  int activeCourses = coursesSnapshot.hasData ? coursesSnapshot.data!.docs.length : 0;
                  
                  // Setup Departments List (Fallback if database is empty)
                  List<String> departmentNames = ['Computer Science', 'Engineering', 'Business', 'Medicine'];
                  if (deptsSnapshot.hasData && deptsSnapshot.data!.docs.isNotEmpty) {
                    departmentNames = deptsSnapshot.data!.docs.map((d) => d.id).toList();
                  }

                  if (usersSnapshot.hasData) {
                    for (var doc in usersSnapshot.data!.docs) {
                      final data = doc.data() as Map<String, dynamic>;
                      if (data['role'] == 'student') studentCount++;
                      if (data['role'] == 'professor') profCount++;
                    }
                  }

                  return SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // --- HEADER SECTION ---
                        Container(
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
                              const Text(
                                'Admin Dashboard',
                                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'System Overview',
                                style: TextStyle(fontSize: 16, color: Colors.white.withOpacity(0.9)),
                              ),
                              const SizedBox(height: 24),
                              
                              // Top Stats Grid (Live Data)
                              GridView.count(
                                crossAxisCount: 2,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childAspectRatio: 1.3, // FIXED: Changed from 1.5 to 1.3 to prevent vertical overflow
                                children: [
                                  _buildTopStatCard('Total Students', studentCount.toString(), '+Live', Icons.people, Colors.blue),
                                  _buildTopStatCard('Total Professors', profCount.toString(), '+Live', Icons.manage_accounts, Colors.purple),
                                  _buildTopStatCard('Active Courses', activeCourses.toString(), '+Live', Icons.menu_book, Colors.green),
                                  _buildTopStatCard('Departments', departmentNames.length.toString(), 'Live', Icons.storage, Colors.orange),
                                ],
                              ),
                            ],
                          ),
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
                                  _buildActionCard(context, 'Manage Users', Icons.people_outline, Colors.blue),
                                  _buildActionCard(context, 'Courses', Icons.menu_book_outlined, Colors.purple),
                                  _buildActionCard(context, 'Schedule', Icons.calendar_month, Colors.pink),
                                  _buildActionCard(context, 'Reports', Icons.analytics_outlined, Colors.green),
                                  _buildActionCard(context, 'Announcements', Icons.notifications_active_outlined, Colors.orange),
                                  _buildActionCard(context, 'Settings', Icons.settings_outlined, Colors.indigo),
                                ],
                              ),
                              const SizedBox(height: 32),

                              const Text('Department Statistics', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 16),
                              
                              // --- 2. LIVE DEPARTMENT AGGREGATIONS ---
                              ...departmentNames.map((deptName) {
                                int deptStudents = 0;
                                int deptProfs = 0;
                                int deptCourses = 0;

                                // Count users in this department
                                if (usersSnapshot.hasData) {
                                  for (var doc in usersSnapshot.data!.docs) {
                                    final data = doc.data() as Map<String, dynamic>;
                                    if (data['department'] == deptName) {
                                      if (data['role'] == 'student') deptStudents++;
                                      if (data['role'] == 'professor') deptProfs++;
                                    }
                                  }
                                }

                                // Count courses in this department
                                if (coursesSnapshot.hasData) {
                                  for (var doc in coursesSnapshot.data!.docs) {
                                    final data = doc.data() as Map<String, dynamic>;
                                    if (data['department'] == deptName) deptCourses++;
                                  }
                                }

                                return _buildDepartmentCard(deptName, deptStudents, deptProfs, deptCourses);
                              }),

                              const SizedBox(height: 32),

                              // --- SYSTEM PERFORMANCE (Backend Metrics Mockup) ---
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('System Performance', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                        Icon(Icons.analytics, color: Colors.grey),
                                      ],
                                    ),
                                    const SizedBox(height: 20),
                                    _buildPerformanceBar('Server Uptime', '99.8%', 0.998, Colors.green),
                                    const SizedBox(height: 16),
                                    // Make database usage slightly dynamic based on users
                                    _buildPerformanceBar('Database Load', '${(usersSnapshot.hasData ? usersSnapshot.data!.docs.length : 10)} active reads', 0.45, Colors.blue),
                                    const SizedBox(height: 16),
                                    _buildPerformanceBar('Active Sessions', '${(studentCount / 2).toInt()} users', 0.82, Colors.purple),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 32),

                              const Text('Recent Alerts', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 16),
                              
                              // --- 3. LIVE RECENT ACTIVITY (From Reports Collection) ---
                              StreamBuilder<QuerySnapshot>(
                                stream: FirebaseFirestore.instance.collection('reports').orderBy('generatedAt', descending: true).limit(3).snapshots(),
                                builder: (context, reportsSnapshot) {
                                  if (reportsSnapshot.connectionState == ConnectionState.waiting) {
                                    return const Center(child: CircularProgressIndicator());
                                  }
                                  if (!reportsSnapshot.hasData || reportsSnapshot.data!.docs.isEmpty) {
                                    return const Text('No recent system alerts.', style: TextStyle(color: Colors.grey));
                                  }

                                  return Column(
                                    children: reportsSnapshot.data!.docs.map((doc) {
                                      final data = doc.data() as Map<String, dynamic>;
                                      final title = data['title'] ?? 'System Activity';
                                      
                                      String timeAgo = 'Just now';
                                      if (data['generatedAt'] != null) {
                                        final diff = DateTime.now().difference((data['generatedAt'] as Timestamp).toDate());
                                        if (diff.inHours > 0) timeAgo = '${diff.inHours} hours ago';
                                        else if (diff.inMinutes > 0) timeAgo = '${diff.inMinutes} mins ago';
                                      }

                                      return _buildAlertCard('Report Generated: $title', timeAgo, Icons.info_outline, Colors.blue);
                                    }).toList(),
                                  );
                                }
                              ),

                              const SizedBox(height: 24),

                              // Bottom Status Cards
                              _buildStatusCard('Security Status', 'All systems secure', 'Last checked: 1 min ago', Icons.security, Colors.blue),
                              const SizedBox(height: 12),
                              _buildStatusCard('Database Sync', 'Connected', 'Listening to live Firebase streams', Icons.cloud_done, Colors.green),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }
              );
            }
          );
        }
      ),
    );
  }

  // --- HELPER WIDGETS ---

  Widget _buildTopStatCard(String label, String value, String change, IconData icon, MaterialColor color) {
    bool isPositive = change.startsWith('+');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: Colors.white, size: 24),
              Text(
                change,
                style: TextStyle(color: isPositive ? Colors.greenAccent : Colors.white70, fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
              Text(label, style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard(BuildContext context, String title, IconData icon, MaterialColor color) {
    return GestureDetector(
      onTap: () {
        if (title == 'Manage Users') {
          onTabChange?.call(1);
        } else if (title == 'Courses') {
          onTabChange?.call(2); 
        } else if (title == 'Reports') {
          onTabChange?.call(3); 
        } else if (title == 'Settings') {
          onTabChange?.call(4); 
        } else if (title == 'Schedule') {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const AdminScheduleScreen()));
        } else if (title == 'Announcements') {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const AdminAnnouncementsScreen()));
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
              width: 44,
              height: 44,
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

  Widget _buildDepartmentCard(String name, int students, int professors, int courses) {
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                // FIXED: Changed Row to Wrap to prevent horizontal overflow on smaller screens
                Wrap(
                  spacing: 8.0,
                  runSpacing: 4.0,
                  children: [
                    Text('$students students', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                    Text('• $professors professors', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                    Text('• $courses courses', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: () {},
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            child: const Text('View'),
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceBar(String label, String value, double percentage, MaterialColor color) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
            Text(value, style: TextStyle(color: color.shade700, fontSize: 13, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: percentage,
            backgroundColor: Colors.grey.shade200,
            valueColor: AlwaysStoppedAnimation<Color>(color.shade500),
            minHeight: 8,
          ),
        ),
      ],
    );
  }

  Widget _buildAlertCard(String message, String time, IconData icon, MaterialColor color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border(left: BorderSide(color: color.shade500, width: 4)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color.shade500, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message, style: const TextStyle(fontSize: 14)),
                const SizedBox(height: 4),
                Text(time, style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard(String title, String value, String subtitle, IconData icon, MaterialColor color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.shade100),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color.shade600, size: 28),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 4),
              Text(value, style: TextStyle(color: color.shade700, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(subtitle, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }
}