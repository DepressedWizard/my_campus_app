import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
  bool _isProcessing = false;
  String? _studentDepartment; // ADDED: Variable to hold their specific department

  @override
  void initState() {
    super.initState();
    _fetchStudentDepartment(); // Fetch their department as soon as the screen loads
  }

  // --- GET THE STUDENT's DEPARTMENT FROM THEIR PROFILE ---
  Future<void> _fetchStudentDepartment() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(currentUserId).get();
      if (mounted && doc.exists) {
        setState(() {
          final data = doc.data() as Map<String, dynamic>;
          // Save their department (or default to 'General' if they don't have one set)
          _studentDepartment = data['department'] ?? 'General'; 
        });
      }
    } catch (e) {
      if (mounted) setState(() => _studentDepartment = 'General'); // Fallback on error
    }
  }

  // --- THE ENROLLMENT ENGINE ---
  Future<void> _enrollInCourse(String courseId, String courseName) async {
    setState(() => _isProcessing = true);
    try {
      // 1. Add the student to the enrollments list
      await FirebaseFirestore.instance.collection('enrollments').add({
        'studentId': currentUserId,
        'courseId': courseId,
        'courseName': courseName,
        'enrolledAt': FieldValue.serverTimestamp(),
      });

      // 2. Tell the Admin dashboard that a new student joined!
      await FirebaseFirestore.instance.collection('courses').doc(courseId).update({
        'students': FieldValue.increment(1),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Successfully enrolled in $courseName!'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error enrolling: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show a loading spinner while we figure out what department they are in
    if (_studentDepartment == null) {
      return Scaffold(
        backgroundColor: Colors.grey.shade50,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Course Catalog',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    // UI UPDATED: Now shows their specific department under the title!
                    Text(
                      '$_studentDepartment Department',
                      style: const TextStyle(fontSize: 14, color: Colors.white70),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // --- MAIN CONTENT AREA ---
          Expanded(
            // Stream 1: What is the student already taking?
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('enrollments')
                  .where('studentId', isEqualTo: currentUserId)
                  .snapshots(),
              builder: (context, enrollmentsSnapshot) {
                
                if (enrollmentsSnapshot.hasError) return const Center(child: Text('Database Error.', style: TextStyle(color: Colors.red)));
                if (enrollmentsSnapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

                // Save a list of IDs the student is already enrolled in
                final Set<String> enrolledCourseIds = enrollmentsSnapshot.data?.docs
                    .map((doc) => (doc.data() as Map<String, dynamic>)['courseId']?.toString().trim() ?? '')
                    .where((id) => id.isNotEmpty).toSet() ?? {};

                // Stream 2: Get courses ONLY FOR THEIR DEPARTMENT
                return StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('courses')
                      .where('department', isEqualTo: _studentDepartment) // <--- THE FILTER FIX IS HERE
                      .snapshots(),
                  builder: (context, coursesSnapshot) {
                    
                    if (coursesSnapshot.hasError) return const Center(child: Text('Error loading courses.', style: TextStyle(color: Colors.red)));
                    if (coursesSnapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                    if (!coursesSnapshot.hasData || coursesSnapshot.data!.docs.isEmpty) {
                      return Center(
                        child: Text(
                          'No $_studentDepartment courses available right now.', 
                          style: const TextStyle(color: Colors.black87)
                        )
                      );
                    }

                    final courses = coursesSnapshot.data!.docs;

                    return ListView.builder(
                      padding: const EdgeInsets.all(24.0),
                      itemCount: courses.length,
                      itemBuilder: (context, index) {
                        final courseDoc = courses[index];
                        final data = courseDoc.data() as Map<String, dynamic>;
                        final courseId = courseDoc.id;
                        
                        final bool isEnrolled = enrolledCourseIds.contains(courseId) || enrolledCourseIds.contains((data['code'] ?? '').toString().trim());

                        return _buildCourseCard(courseId, data, isEnrolled);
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

  // --- HELPER WIDGET ---
  Widget _buildCourseCard(String courseId, Map<String, dynamic> data, bool isEnrolled) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data['name'] ?? 'Unknown Course',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(8)),
                          child: Text(
                            data['code'] ?? 'N/A', 
                            style: TextStyle(color: Colors.blue.shade700, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
                          child: Text(
                            '${data['credits'] ?? 3} Credits', 
                            style: TextStyle(color: Colors.grey.shade700, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(Icons.person_outline, size: 16, color: Colors.grey.shade600),
              const SizedBox(width: 4),
              Text(data['professor'] ?? 'TBA', style: TextStyle(color: Colors.grey.shade800, fontSize: 13)),
              const Spacer(),
              Icon(Icons.calendar_today, size: 16, color: Colors.grey.shade600),
              const SizedBox(width: 4),
              Text(data['day'] ?? 'TBA', style: TextStyle(color: Colors.grey.shade800, fontSize: 13)),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1),
          ),
          
          // ACTION BUTTON AREA
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: (isEnrolled || _isProcessing) ? null : () => _enrollInCourse(courseId, data['name'] ?? 'Course'),
              style: ElevatedButton.styleFrom(
                backgroundColor: isEnrolled ? Colors.grey.shade200 : Colors.blue.shade600,
                foregroundColor: isEnrolled ? Colors.green.shade700 : Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _isProcessing && !isEnrolled
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(isEnrolled ? Icons.check_circle : Icons.add_circle_outline, size: 20),
                        const SizedBox(width: 8),
                        Text(isEnrolled ? 'Enrolled' : 'Enroll Now', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}