import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final String currentUserId = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: Colors.grey.shade50, 
      body: Column(
        children: [
          // --- HEADER SECTION ---
          Container(
            padding: const EdgeInsets.only(top: 60, left: 16, right: 24, bottom: 24),
            decoration: const BoxDecoration(
              color: Colors.blue,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 8),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Weekly Schedule', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                    Text('Spring Semester 2026', style: TextStyle(fontSize: 14, color: Colors.white70)),
                  ],
                ),
              ],
            ),
          ),

          // --- MAIN CONTENT AREA (LIVE DATA) ---
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('enrollments').where('studentId', isEqualTo: currentUserId).snapshots(),
              builder: (context, enrollmentsSnapshot) {
                
                if (enrollmentsSnapshot.hasError) return Center(child: Text('Database Error.', style: TextStyle(color: Colors.red)));
                if (enrollmentsSnapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (!enrollmentsSnapshot.hasData || enrollmentsSnapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('You are not enrolled in any courses yet.', style: TextStyle(color: Colors.black87)));
                }

                final Set<String> enrolledCourseIds = enrollmentsSnapshot.data!.docs
                    .map((doc) => (doc.data() as Map<String, dynamic>)['courseId']?.toString().trim() ?? '')
                    .where((id) => id.isNotEmpty).toSet();

                return StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('courses').snapshots(),
                  builder: (context, coursesSnapshot) {
                    
                    if (coursesSnapshot.hasError) return Center(child: Text('Error loading courses.', style: TextStyle(color: Colors.red)));
                    if (coursesSnapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                    if (!coursesSnapshot.hasData || coursesSnapshot.data!.docs.isEmpty) {
                      return const Center(child: Text('No course data available.', style: TextStyle(color: Colors.black87)));
                    }

                    Map<String, List<Map<String, dynamic>>> groupedSchedule = {
                      'Monday': [], 'Tuesday': [], 'Wednesday': [], 'Thursday': [], 'Friday': [], 'Saturday': [], 'Sunday': []
                    };
                    final List<MaterialColor> cardColors = [Colors.blue, Colors.purple, Colors.pink, Colors.green, Colors.orange, Colors.indigo];
                    int colorIndex = 0;

                    for (var doc in coursesSnapshot.data!.docs) {
                      final data = doc.data() as Map<String, dynamic>;
                      final String docId = doc.id.trim();
                      final String courseCode = (data['code'] ?? '').toString().trim();
                      
                      if (enrolledCourseIds.contains(docId) || enrolledCourseIds.contains(courseCode)) {
                        String rawDay = (data['day'] ?? 'Monday').toString().trim().toLowerCase();
                        String cleanDay = 'Monday';
                        if (rawDay == 'tuesday') cleanDay = 'Tuesday';
                        else if (rawDay == 'wednesday') cleanDay = 'Wednesday';
                        else if (rawDay == 'thursday') cleanDay = 'Thursday';
                        else if (rawDay == 'friday') cleanDay = 'Friday';
                        else if (rawDay == 'saturday') cleanDay = 'Saturday';
                        else if (rawDay == 'sunday') cleanDay = 'Sunday';

                        groupedSchedule[cleanDay]!.add({
                          'course': data['name'] ?? data['code'] ?? 'Unknown Course',
                          'time': data['time'] ?? 'TBA',
                          'room': data['room'] ?? 'TBA',
                          'professor': data['professorName'] ?? data['professor'] ?? 'TBA',
                          'color': cardColors[colorIndex % cardColors.length],
                        });
                        colorIndex++;
                      }
                    }

                    List<Map<String, dynamic>> finalSchedule = [];
                    for (String day in ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday']) {
                      if (groupedSchedule[day]!.isNotEmpty) {
                        groupedSchedule[day]!.sort((a, b) => a['time'].compareTo(b['time']));
                        finalSchedule.add({'day': day, 'classes': groupedSchedule[day]});
                      }
                    }

                    if (finalSchedule.isEmpty) return const Center(child: Text('Your enrolled courses have no schedule data.', style: TextStyle(color: Colors.black87)));

                    return ListView.builder(
                      padding: const EdgeInsets.all(24.0),
                      itemCount: finalSchedule.length,
                      itemBuilder: (context, index) {
                        final dayData = finalSchedule[index];
                        final List classes = dayData['classes'];

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 24.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(dayData['day'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                              const SizedBox(height: 12),
                              ...classes.map((classItem) => _buildClassCard(classItem)),
                            ],
                          ),
                        );
                      },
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

  Widget _buildClassCard(Map<String, dynamic> classItem) {
    MaterialColor color = classItem['color'];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: color.shade50, 
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.shade200),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  classItem['course'],
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87), // FORCED BLACK TEXT
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                classItem['time'],
                style: const TextStyle(color: Colors.black87, fontSize: 13, fontWeight: FontWeight.bold), // FORCED BLACK TEXT
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.location_on, size: 16, color: Colors.black54), // VISIBLE ICON
              const SizedBox(width: 4),
              Text(classItem['room'], style: const TextStyle(color: Colors.black87, fontSize: 13)), // FORCED BLACK TEXT
              const SizedBox(width: 16),
              const Icon(Icons.person, size: 16, color: Colors.black54), // VISIBLE ICON
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  classItem['professor'], 
                  style: const TextStyle(color: Colors.black87, fontSize: 13), // FORCED BLACK TEXT
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}