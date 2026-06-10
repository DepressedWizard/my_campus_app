import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfessorAttendanceScreen extends StatefulWidget {
  const ProfessorAttendanceScreen({super.key});

  @override
  State<ProfessorAttendanceScreen> createState() => _ProfessorAttendanceScreenState();
}

class _ProfessorAttendanceScreenState extends State<ProfessorAttendanceScreen> {
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
  
  String? selectedCourseId;
  String todayDate = DateTime.now().toString().split(' ')[0]; // YYYY-MM-DD

  // Format date for the header UI
  String get formattedToday {
    final now = DateTime.now();
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return 'Today - ${months[now.month - 1]} ${now.day}, ${now.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: Column(
        children: [
          // --- HEADER SECTION ---
          Container(
            padding: const EdgeInsets.only(top: 60, left: 16, right: 24, bottom: 24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.blue.shade800, Colors.blue.shade500],
              ),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Live Attendance',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formattedToday,
                        style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.9)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // --- 1. LIVE COURSE SELECTOR (FILTERED FOR THIS PROFESSOR) ---
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('courses')
                .where('professorId', isEqualTo: currentUserId) // THIS FILTERS THE LIVE DATA!
                .snapshots(),
            builder: (context, courseSnapshot) {
              if (courseSnapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(height: 60, child: Center(child: LinearProgressIndicator()));
              }

              if (!courseSnapshot.hasData || courseSnapshot.data!.docs.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(24.0),
                  child: Text('You have no assigned courses yet.', style: TextStyle(color: Colors.grey)),
                );
              }

              final courses = courseSnapshot.data!.docs;
              
              // Auto-select the first course if none is selected
              if (selectedCourseId == null && courses.isNotEmpty) {
                Future.microtask(() => setState(() => selectedCourseId = courses.first.id));
              }

              return Container(
                margin: const EdgeInsets.only(top: 24),
                height: 45,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  itemCount: courses.length,
                  itemBuilder: (context, index) {
                    final course = courses[index].data() as Map<String, dynamic>;
                    final courseId = courses[index].id;
                    final isSelected = selectedCourseId == courseId;
                    
                    return GestureDetector(
                      onTap: () => setState(() => selectedCourseId = courseId),
                      child: Container(
                        margin: const EdgeInsets.only(right: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        decoration: BoxDecoration(
                          color: isSelected ? Colors.blue : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isSelected ? Colors.blue : Colors.grey.shade300),
                          boxShadow: isSelected
                              ? [BoxShadow(color: Colors.blue.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))]
                              : [],
                        ),
                        child: Center(
                          child: Text(
                            course['name'] ?? course['code'] ?? 'Unnamed',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isSelected ? Colors.white : Colors.black87,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            }
          ),

          // --- 2. MAIN CONTENT AREA (ROSTER & STATS) ---
          Expanded(
            child: selectedCourseId == null 
              ? const Center(child: Text('Please select a course'))
              : StreamBuilder<QuerySnapshot>(
                  // Stream A: Get everyone enrolled in this specific class
                  stream: FirebaseFirestore.instance.collection('enrollments').where('courseId', isEqualTo: selectedCourseId).snapshots(),
                  builder: (context, enrollmentSnapshot) {
                    
                    return StreamBuilder<QuerySnapshot>(
                      // Stream B: Get today's attendance for this class
                      stream: FirebaseFirestore.instance
                          .collection('attendance')
                          .where('courseId', isEqualTo: selectedCourseId)
                          .where('date', isEqualTo: todayDate)
                          .snapshots(),
                      builder: (context, attendanceSnapshot) {
                        
                        if (enrollmentSnapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }

                        // Build a fast lookup map of students who checked in today
                        Map<String, Map<String, dynamic>> checkInsToday = {};
                        if (attendanceSnapshot.hasData) {
                          for (var doc in attendanceSnapshot.data!.docs) {
                            final data = doc.data() as Map<String, dynamic>;
                            checkInsToday[data['studentId']] = data;
                          }
                        }

                        // Build the Live Roster
                        List<Map<String, dynamic>> liveRoster = [];
                        int presentCount = 0;
                        int absentCount = 0;
                        int lateCount = 0;

                        if (enrollmentSnapshot.hasData) {
                          for (var doc in enrollmentSnapshot.data!.docs) {
                            final enrollment = doc.data() as Map<String, dynamic>;
                            final studentId = enrollment['studentId'];
                            
                            // Check if this student checked in today
                            final checkIn = checkInsToday[studentId];
                            
                            String status = 'absent';
                            String time = '-';
                            String location = '-';

                            if (checkIn != null) {
                              status = checkIn['status'] ?? 'present';
                              time = checkIn['time'] ?? 'Unknown Time';
                              location = 'Inside Campus';
                              
                              if (status == 'present') presentCount++;
                              if (status == 'late') lateCount++;
                            } else {
                              absentCount++;
                            }

                            liveRoster.add({
                              'id': studentId.toString().substring(0, 8).toUpperCase(),
                              'rawId': studentId,
                              'name': enrollment['studentName'] ?? enrollment['studentEmail'] ?? 'Unknown Student',
                              'status': status,
                              'time': time,
                              'location': location,
                            });
                          }
                        }

                        // Sort the roster: Present students bubble to the top
                        liveRoster.sort((a, b) => a['status'].compareTo(b['status']));

                        return SingleChildScrollView(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // --- LIVE STATS GRID ---
                              Row(
                                children: [
                                  Expanded(child: _buildStatCard(presentCount.toString(), 'Present', Icons.check_circle, Colors.green)),
                                  const SizedBox(width: 12),
                                  Expanded(child: _buildStatCard(absentCount.toString(), 'Absent', Icons.cancel, Colors.red)),
                                  const SizedBox(width: 12),
                                  Expanded(child: _buildStatCard(lateCount.toString(), 'Late', Icons.watch_later, Colors.orange)),
                                ],
                              ),
                              const SizedBox(height: 24),

                              // --- DATA TABLE CARD ---
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
                                ),
                                child: Column(
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.all(20.0),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text('Live Roster (${liveRoster.length})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                          ElevatedButton.icon(
                                            onPressed: () {
                                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Exporting to CSV...')));
                                            },
                                            icon: const Icon(Icons.download, size: 16),
                                            label: const Text('Export'),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.grey.shade100,
                                              foregroundColor: Colors.black87,
                                              elevation: 0,
                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Divider(height: 1),
                                    
                                    if (liveRoster.isEmpty)
                                      const Padding(
                                        padding: EdgeInsets.all(32.0),
                                        child: Text('No students enrolled in this course yet.', style: TextStyle(color: Colors.grey)),
                                      )
                                    else
                                      SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        child: DataTable(
                                          headingTextStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
                                          dataRowMaxHeight: 65,
                                          columns: const [
                                            DataColumn(label: Text('Student ID')),
                                            DataColumn(label: Text('Name')),
                                            DataColumn(label: Text('Status')),
                                            DataColumn(label: Text('Time')),
                                            DataColumn(label: Text('Location')),
                                            DataColumn(label: Text('Override')), 
                                          ],
                                          rows: liveRoster.map((student) {
                                            return DataRow(
                                              cells: [
                                                DataCell(Text(student['id'])),
                                                DataCell(Text(student['name'], style: const TextStyle(fontWeight: FontWeight.w500))),
                                                DataCell(_buildStatusChip(student['status'])),
                                                DataCell(Text(student['time'], style: TextStyle(color: Colors.grey.shade600))),
                                                DataCell(Text(student['location'], style: TextStyle(color: Colors.grey.shade600))),
                                                DataCell(
                                                  IconButton(
                                                    icon: const Icon(Icons.edit, size: 18, color: Colors.blue),
                                                    onPressed: () => _manualOverride(student['rawId'], student['name'], student['status']),
                                                  )
                                                ),
                                              ],
                                            );
                                          }).toList(),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 32),
                            ],
                          ),
                        );
                      }
                    );
                  }
                ),
          ),
        ],
      ),
    );
  }

  // --- MANUAL OVERRIDE (Pushes to Firebase) ---
  void _manualOverride(String studentId, String studentName, String currentStatus) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Override: $studentName'),
        content: const Text('Manually update this student\'s attendance for today?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            onPressed: () async {
              await FirebaseFirestore.instance.collection('attendance').add({
                'studentId': studentId,
                'courseId': selectedCourseId, 
                'status': 'present',
                'date': todayDate,
                'time': '${TimeOfDay.now().format(context)} (Manual)',
                'timestamp': FieldValue.serverTimestamp(),
              });
              if (mounted) Navigator.pop(context);
            },
            child: const Text('Mark Present', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // --- HELPER WIDGETS ---
  Widget _buildStatCard(String value, String label, IconData icon, MaterialColor color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: color.shade50, shape: BoxShape.circle),
            child: Icon(icon, color: color.shade600, size: 24),
          ),
          const SizedBox(height: 12),
          Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color.shade600)),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
        ],
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color bgColor;
    Color textColor;

    if (status == 'present') {
      bgColor = Colors.green.shade50;
      textColor = Colors.green.shade700;
    } else if (status == 'absent') {
      bgColor = Colors.red.shade50;
      textColor = Colors.red.shade700;
    } else {
      bgColor = Colors.orange.shade50;
      textColor = Colors.orange.shade700;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(20)),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(color: textColor, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }
}