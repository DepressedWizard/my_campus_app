import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'liveness_screen.dart'; // Make sure you created this file from the previous step!

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;

  // --- UI STATE ---
  bool isScanning = false;
  bool attendanceMarked = false;
  String? selectedCourseId;
  String? selectedCourseName;
  
  // --- GEOFENCE STATE ---
  bool isLoadingLocation = true;
  bool isInCampus = false;
  String locationMessage = 'Locating GPS...';
  
  // LIVE TEST COORDINATES: 29°58'21.1"N 31°30'45.6"E
  final double classroomLat = 30.04875; 
  final double classroomLng = 31.4685;
  final double maxAllowedDistance = 250.0; 

  @override
  void initState() {
    super.initState();
    _checkLocation();
  }

  // --- 1. THE GEOFENCE ENGINE ---
  Future<void> _checkLocation() async {
    setState(() {
      isLoadingLocation = true;
      locationMessage = 'Acquiring satellite lock...';
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw 'Location disabled on phone.';

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) throw 'Permissions denied.';
      }
      if (permission == LocationPermission.deniedForever) throw 'Permissions permanently denied.';

      Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);

      double distanceInMeters = Geolocator.distanceBetween(
        position.latitude, position.longitude, classroomLat, classroomLng
      );

      if (mounted) {
        setState(() {
          if (distanceInMeters <= maxAllowedDistance) {
            isInCampus = true;
            locationMessage = 'Inside Campus (${distanceInMeters.toStringAsFixed(0)}m)';
          } else {
            isInCampus = false;
            locationMessage = 'Outside Campus (${distanceInMeters.toStringAsFixed(0)}m away)';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isInCampus = false;
          locationMessage = e.toString();
        });
      }
    } finally {
      if (mounted) setState(() => isLoadingLocation = false);
    }
  }

  // --- 2. MARK LIVE ATTENDANCE (VIA ML KIT CAMERA) ---
  void _handleMarkAttendance() async {
    // Double check that they passed the Geofence AND selected a course
    if (!isInCampus || selectedCourseId == null) return;

    // Open the Liveness Camera Screen!
    final bool? success = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LivenessScreen(
          courseId: selectedCourseId!,
          courseName: selectedCourseName!,
        ),
      ),
    );

    // If the camera screen pushed to Firebase successfully, update our UI to show the green checkmark
    if (success == true && mounted) {
      setState(() {
        attendanceMarked = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: Column(
        children: [
          // Header Section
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
                const Text(
                  'Attendance',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ],
            ),
          ),

          // Main Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- LIVE COURSE SELECTOR ---
                  const Text('1. Select Course', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  
                  StreamBuilder<QuerySnapshot>(
                    // Fetch ONLY the courses this specific student is enrolled in
                    stream: FirebaseFirestore.instance.collection('enrollments').where('studentId', isEqualTo: currentUserId).snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const SizedBox(height: 50, child: Center(child: CircularProgressIndicator()));
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(12)),
                          child: const Text('You are not enrolled in any courses yet. Go to the Courses tab to enroll first.', style: TextStyle(color: Colors.orange)),
                        );
                      }

                      final enrolledCourses = snapshot.data!.docs;

                      return SizedBox(
                        height: 50,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: enrolledCourses.length,
                          itemBuilder: (context, index) {
                            final data = enrolledCourses[index].data() as Map<String, dynamic>;
                            final cId = data['courseId'];
                            final cName = data['courseName'] ?? 'Unknown Course';
                            final isSelected = selectedCourseId == cId;

                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  selectedCourseId = cId;
                                  selectedCourseName = cName;
                                  attendanceMarked = false; // Reset status if they change class
                                });
                              },
                              child: Container(
                                margin: const EdgeInsets.only(right: 12),
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                decoration: BoxDecoration(
                                  color: isSelected ? Colors.blue : Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: isSelected ? Colors.blue : Colors.grey.shade300),
                                  boxShadow: isSelected ? [BoxShadow(color: Colors.blue.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))] : [],
                                ),
                                child: Center(
                                  child: Text(
                                    cName,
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
                  const SizedBox(height: 32),

                  // --- MAIN SCANNER CARD ---
                  const Text('2. Verify Identity', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),

                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Location Status
                        Row(
                          children: [
                            isLoadingLocation 
                                ? const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2))
                                : Icon(
                                    Icons.location_on,
                                    color: isInCampus ? Colors.green : Colors.red,
                                    size: 28,
                                  ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Location Status', style: TextStyle(fontWeight: FontWeight.bold)),
                                  Text(
                                    locationMessage,
                                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.refresh),
                              color: Colors.blue,
                              onPressed: isLoadingLocation ? null : _checkLocation,
                            )
                          ],
                        ),
                        const SizedBox(height: 32),

                        // Dynamic Scanner UI
                        if (!attendanceMarked) ...[
                          Container(
                            width: 120, height: 120,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              border: Border.all(color: Colors.grey.shade300, width: 4),
                              borderRadius: BorderRadius.circular(32),
                            ),
                            child: Icon(Icons.camera_alt, color: Colors.grey.shade400, size: 48),
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              // Ensure they passed the Geofence AND selected a course!
                              onPressed: (isInCampus && selectedCourseId != null) ? _handleMarkAttendance : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                disabledBackgroundColor: Colors.grey.shade300,
                              ),
                              child: Text(
                                selectedCourseId == null 
                                  ? 'Select a course first' 
                                  : (isInCampus ? 'Open Camera' : 'Move Closer to Campus'), 
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)
                              ),
                            ),
                          ),
                        ] else ...[
                          const Icon(Icons.check_circle, color: Colors.green, size: 80),
                          const SizedBox(height: 16),
                          const Text('Attendance Marked!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                          Text(TimeOfDay.now().format(context), style: TextStyle(color: Colors.grey.shade600)),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // --- LIVE ATTENDANCE HISTORY FROM FIREBASE ---
                  const Text('My Attendance History', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('attendance')
                        .where('studentId', isEqualTo: currentUserId)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Container(
                          padding: const EdgeInsets.all(24),
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade200)
                          ),
                          child: const Center(
                            child: Text('No attendance records yet.', style: TextStyle(color: Colors.grey)),
                          ),
                        );
                      }

                      final docs = snapshot.data!.docs.toList();
                      docs.sort((a, b) {
                        final aTime = (a.data() as Map<String, dynamic>)['timestamp'] as Timestamp?;
                        final bTime = (b.data() as Map<String, dynamic>)['timestamp'] as Timestamp?;
                        if (aTime == null || bTime == null) return 0;
                        return bTime.compareTo(aTime); 
                      });

                      return Column(
                        children: docs.map((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          return _buildHistoryCard(data);
                        }).toList(),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(Map<String, dynamic> record) {
    bool isPresent = record['status'] == 'present';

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
                Icon(isPresent ? Icons.check_circle : Icons.cancel, color: isPresent ? Colors.green : Colors.red, size: 28),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(record['course'] ?? 'Unknown Course', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15), overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Text('${record['date'] ?? ''} • ${record['time'] ?? ''}', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isPresent ? Colors.green.shade50 : Colors.red.shade50,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              (record['status'] ?? 'Unknown').toString().toUpperCase(),
              style: TextStyle(color: isPresent ? Colors.green.shade700 : Colors.red.shade700, fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}