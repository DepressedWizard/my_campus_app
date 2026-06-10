import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../shared/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
  final String currentUserEmail = FirebaseAuth.instance.currentUser!.email ?? 'No Email';

  // --- EDIT PROFILE POPUP ---
  Future<void> _showEditProfileDialog(Map<String, dynamic> currentData) async {
    final nameController = TextEditingController(text: currentData['name'] ?? '');
    final phoneController = TextEditingController(text: currentData['phone'] ?? '');

    bool hasDepartment = currentData.containsKey('department') && 
                         currentData['department'] != null && 
                         currentData['department'] != 'Not Selected';
                         
    String? selectedDepartment = hasDepartment ? currentData['department'] : null;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Text('Edit Profile', style: TextStyle(fontWeight: FontWeight.bold)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: const Icon(Icons.person_outline),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Phone Number',
                      prefixIcon: const Icon(Icons.phone_outlined),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // --- THE DEPARTMENT SELECTOR LOGIC ---
                  if (hasDepartment)
                    TextField(
                      controller: TextEditingController(text: selectedDepartment),
                      enabled: false,
                      decoration: InputDecoration(
                        labelText: 'Department (Locked)',
                        prefixIcon: const Icon(Icons.school_outlined),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        helperText: 'Contact an Admin to change your department.',
                        helperStyle: const TextStyle(color: Colors.orange),
                        disabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    )
                  else
                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance.collection('departments').snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const LinearProgressIndicator();
                        }

                        List<String> deptList = [];
                        if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                          deptList = snapshot.data!.docs.map((doc) => doc.id).toList();
                        } else {
                          deptList = ['Computer Science', 'Information Security', 'Engineering', 'Business', 'Medicine'];
                        }

                        return DropdownButtonFormField<String>(
                          value: selectedDepartment,
                          hint: const Text('Select Department'),
                          decoration: InputDecoration(
                            labelText: 'Department (Choose Once)',
                            prefixIcon: const Icon(Icons.school_outlined),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          items: deptList.map((dept) {
                            return DropdownMenuItem(value: dept, child: Text(dept));
                          }).toList(),
                          onChanged: (val) {
                            setDialogState(() => selectedDepartment = val);
                          },
                        );
                      },
                    ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade600,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () async {
                    final String newName = nameController.text.trim();
                    final String newPhone = phoneController.text.trim();

                    await FirebaseAuth.instance.currentUser!.updateDisplayName(newName);

                    Map<String, dynamic> updateData = {
                      'name': newName,
                      'phone': newPhone,
                    };

                    if (!hasDepartment && selectedDepartment != null) {
                      updateData['department'] = selectedDepartment;
                    }

                    await FirebaseFirestore.instance.collection('users').doc(currentUserId).set(
                      updateData, 
                      SetOptions(merge: true)
                    ); 
                    
                    if (mounted) Navigator.pop(context);
                  },
                  child: const Text('Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('users').doc(currentUserId).snapshots(),
        builder: (context, userSnapshot) {
          
          if (userSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          Map<String, dynamic> userData = {};
          if (userSnapshot.hasData && userSnapshot.data!.exists) {
            userData = userSnapshot.data!.data() as Map<String, dynamic>;
          }

          final String name = userData['name'] ?? 'Set up your name';
          final String phone = userData['phone'] ?? 'Add phone number';
          final String department = userData['department'] ?? 'Not Selected';
          final String studentId = userData['studentId'] ?? currentUserId.substring(0, 8).toUpperCase();
          final String gpa = userData['gpa']?.toString() ?? 'N/A'; // Live GPA from Admin!

          return Column(
            children: [
              // --- HEADER SECTION ---
              Container(
                width: double.infinity,
                padding: const EdgeInsets.only(top: 60, bottom: 40),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Colors.blue.shade600, Colors.blue.shade400],
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withOpacity(0.3), width: 4),
                      ),
                      child: const Icon(Icons.person, size: 48, color: Colors.white),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_square, color: Colors.white70, size: 20),
                          onPressed: () => _showEditProfileDialog(userData),
                          tooltip: 'Edit Profile',
                        )
                      ],
                    ),
                    Text(
                      'Student ID: $studentId',
                      style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.9)),
                    ),
                  ],
                ),
              ),

              // --- MAIN CONTENT AREA ---
              Expanded(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Transform.translate(
                          offset: const Offset(0, -24),
                          child: Column(
                            children: [
                              _buildSectionCard(
                                title: 'Personal Information',
                                child: Column(
                                  children: [
                                    _buildInfoRow(Icons.email_outlined, 'Email', currentUserEmail),
                                    const Divider(height: 24),
                                    _buildInfoRow(Icons.phone_outlined, 'Phone', phone),
                                    const Divider(height: 24),
                                    _buildInfoRow(Icons.school_outlined, 'Department', department),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),

                              // --- LIVE ACADEMIC STATS ---
                              _buildSectionCard(
                                title: 'Academic Stats',
                                child: StreamBuilder<QuerySnapshot>(
                                  // Fetch Student's Course Count
                                  stream: FirebaseFirestore.instance.collection('enrollments').where('studentId', isEqualTo: currentUserId).snapshots(),
                                  builder: (context, enrollSnapshot) {
                                    
                                    return StreamBuilder<QuerySnapshot>(
                                      // Fetch Student's Attendance Records
                                      stream: FirebaseFirestore.instance.collection('attendance').where('studentId', isEqualTo: currentUserId).snapshots(),
                                      builder: (context, attendanceSnapshot) {
                                        
                                        // 1. Calculate Course Count
                                        int courseCount = enrollSnapshot.hasData ? enrollSnapshot.data!.docs.length : 0;

                                        // 2. Calculate Real Attendance Percentage
                                        String attendanceRate = 'N/A';
                                        if (attendanceSnapshot.hasData && attendanceSnapshot.data!.docs.isNotEmpty) {
                                          int totalClasses = attendanceSnapshot.data!.docs.length;
                                          int presentClasses = attendanceSnapshot.data!.docs.where((doc) {
                                            final data = doc.data() as Map<String, dynamic>;
                                            return data['status'] == 'present';
                                          }).length;
                                          
                                          attendanceRate = '${((presentClasses / totalClasses) * 100).toStringAsFixed(0)}%';
                                        }

                                        return Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                                          children: [
                                            _buildStatColumn(gpa, 'GPA'),
                                            _buildStatColumn(attendanceRate, 'Attendance'),
                                            _buildStatColumn(courseCount.toString(), 'Courses'),
                                          ],
                                        );
                                      }
                                    );
                                  }
                                ),
                              ),
                            ],
                          ),
                        ),

                        const Text('Settings', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),

                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
                            ],
                          ),
                          child: Column(
                            children: [
                              _buildSettingsTile(Icons.settings_outlined, 'Account Settings'),
                              _buildSettingsTile(Icons.notifications_outlined, 'Notifications'),
                              _buildSettingsTile(Icons.dark_mode_outlined, 'Dark Mode'),
                              _buildSettingsTile(Icons.security_outlined, 'Privacy & Security'),
                              _buildSettingsTile(Icons.help_outline, 'Help & Support', isLast: true),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              await FirebaseAuth.instance.signOut();
                              if (context.mounted) {
                                Navigator.pushAndRemoveUntil(
                                  context,
                                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                                  (Route<dynamic> route) => false,
                                );
                              }
                            },
                            icon: const Icon(Icons.logout, color: Colors.red),
                            label: const Text('Logout', style: TextStyle(color: Colors.red, fontSize: 16)),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              side: BorderSide(color: Colors.red.shade200),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        }
      ),
    );
  }

  // --- UI HELPERS ---
  Widget _buildSectionCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Colors.blue.shade50, shape: BoxShape.circle),
          child: Icon(icon, size: 20, color: Colors.blue.shade700),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatColumn(String value, String label) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blue)),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
      ],
    );
  }

  Widget _buildSettingsTile(IconData icon, String title, {bool isLast = false}) {
    return Column(
      children: [
        ListTile(
          leading: Icon(icon, color: Colors.grey.shade600),
          title: Text(title, style: const TextStyle(fontSize: 15)),
          trailing: Icon(Icons.chevron_right, color: Colors.grey.shade400),
          onTap: () {},
        ),
        if (!isLast) Divider(height: 1, indent: 56, color: Colors.grey.shade200),
      ],
    );
  }
}