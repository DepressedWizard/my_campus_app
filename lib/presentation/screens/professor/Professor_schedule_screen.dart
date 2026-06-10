import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfessorScheduleScreen extends StatelessWidget {
  const ProfessorScheduleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final String currentUserId = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: Colors.grey.shade50, // Force light background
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
                    Text(
                      'Teaching Schedule',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Spring Semester 2026',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // --- MAIN CONTENT AREA (LIVE DATA) ---
          Expanded(
            // PROFESSOR LOGIC: Only 1 Stream needed! Just get their assigned courses.
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('courses')
                  .where('professorId', isEqualTo: currentUserId)
                  .snapshots(),
              builder: (context, coursesSnapshot) {
                
                if (coursesSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!coursesSnapshot.hasData || coursesSnapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text(
                      'You have no classes scheduled.',
                      style: TextStyle(color: Colors.black87, fontSize: 16),
                    ),
                  );
                }

                // Setup our days of the week buckets
                Map<String, List<Map<String, dynamic>>> groupedSchedule = {
                  'Monday': [], 'Tuesday': [], 'Wednesday': [], 'Thursday': [], 'Friday': [], 'Saturday': [], 'Sunday': []
                };

                // Pretty colors to cycle through for the UI
                final List<MaterialColor> cardColors = [
                  Colors.blue, Colors.purple, Colors.pink, Colors.green, Colors.orange, Colors.indigo
                ];
                int colorIndex = 0;

                // Group the professor's courses
                for (var doc in coursesSnapshot.data!.docs) {
                  final data = doc.data() as Map<String, dynamic>;
                  
                  // Clean up the day text just in case the admin typed it weirdly
                  String rawDay = (data['day'] ?? 'Monday').toString().trim().toLowerCase();
                  String cleanDay = 'Monday';
                  if (rawDay == 'tuesday') cleanDay = 'Tuesday';
                  else if (rawDay == 'wednesday') cleanDay = 'Wednesday';
                  else if (rawDay == 'thursday') cleanDay = 'Thursday';
                  else if (rawDay == 'friday') cleanDay = 'Friday';
                  else if (rawDay == 'saturday') cleanDay = 'Saturday';
                  else if (rawDay == 'sunday') cleanDay = 'Sunday';
                  
                  final courseItem = {
                    'course': data['name'] ?? data['code'] ?? 'Unknown Course',
                    'time': data['time'] ?? 'TBA',
                    'room': data['room'] ?? 'TBA',
                    'students': data['students'] ?? 0, // Showing student count instead of Prof Name
                    'color': cardColors[colorIndex % cardColors.length],
                  };

                  groupedSchedule[cleanDay]!.add(courseItem);
                  colorIndex++;
                }

                // Convert our grouped map into the List format the UI expects
                List<Map<String, dynamic>> finalSchedule = [];
                for (String day in ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday']) {
                  if (groupedSchedule[day]!.isNotEmpty) {
                    // Sort classes within the same day by time
                    groupedSchedule[day]!.sort((a, b) => a['time'].compareTo(b['time']));

                    finalSchedule.add({
                      'day': day,
                      'classes': groupedSchedule[day],
                    });
                  }
                }

                if (finalSchedule.isEmpty) {
                  return const Center(child: Text('Schedule data is incomplete.', style: TextStyle(color: Colors.black87)));
                }

                // BUILD THE UI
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
                          // Day Title
                          Text(
                            dayData['day'],
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87, // Forced Dark
                            ),
                          ),
                          const SizedBox(height: 12),
                          
                          // Classes for that day
                          ...classes.map((classItem) => _buildClassCard(classItem)),
                        ],
                      ),
                    );
                  },
                );
              }
            ),
          ),
        ],
      ),
    );
  }

  // Helper method to build the individual class cards
  Widget _buildClassCard(Map<String, dynamic> classItem) {
    MaterialColor color = classItem['color'];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border(
          left: BorderSide(color: color.shade300, width: 4),
          top: BorderSide(color: Colors.grey.shade300),
          right: BorderSide(color: Colors.grey.shade300),
          bottom: BorderSide(color: Colors.grey.shade300),
        ),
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
                  style: const TextStyle(
                    fontWeight: FontWeight.bold, 
                    fontSize: 16,
                    color: Colors.black87, // Forced Dark
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                classItem['time'],
                style: TextStyle(
                  color: Colors.grey.shade800, // Forced Dark
                  fontSize: 13,
                  fontWeight: FontWeight.w500
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.location_on_outlined, size: 16, color: Colors.grey.shade800),
              const SizedBox(width: 4),
              Text(
                classItem['room'], 
                style: TextStyle(color: Colors.grey.shade800, fontSize: 13)
              ),
              const SizedBox(width: 16),
              Icon(Icons.people_outline, size: 16, color: Colors.grey.shade800), // Changed icon to people
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${classItem['students']} Enrolled', // Showing student count
                  style: TextStyle(color: Colors.grey.shade800, fontSize: 13),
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