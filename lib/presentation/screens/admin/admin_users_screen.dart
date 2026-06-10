import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  String selectedRole = 'all';
  String searchQuery = '';

  // --- DROP STUDENT FROM COURSE ENGINE ---
  Future<void> _dropCourse(BuildContext context, String enrollmentId, String courseId, String courseName) async {
    // Confirm before dropping
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Drop Course'),
        content: Text('Are you sure you want to drop this student from $courseName?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Drop Student'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      // 1. Delete the enrollment record
      await FirebaseFirestore.instance.collection('enrollments').doc(enrollmentId).delete();

      // 2. Decrement the student count in the courses collection
      if (courseId.isNotEmpty) {
        await FirebaseFirestore.instance.collection('courses').doc(courseId).update({
          'students': FieldValue.increment(-1),
        });
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Student dropped successfully'), backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error dropping course: $e'), backgroundColor: Colors.red));
      }
    }
  }

  // --- EDIT USER POPUP (ADMIN POWER) ---
  Future<void> _showEditUserDialog(String userId, Map<String, dynamic> userData) async {
    String currentRole = userData['role'] ?? 'student';
    String currentStatus = userData['status'] ?? 'active';
    String? currentDepartment = userData['department'];
    
    // Add a controller to read/write the GPA
    TextEditingController gpaController = TextEditingController(
      text: userData['gpa']?.toString() ?? '',
    );

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text('Edit ${userData['name'] ?? 'User'}', style: const TextStyle(fontWeight: FontWeight.bold)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Change Role
                    DropdownButtonFormField<String>(
                      value: currentRole,
                      decoration: InputDecoration(
                        labelText: 'Role',
                        prefixIcon: const Icon(Icons.badge_outlined),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'student', child: Text('Student')),
                        DropdownMenuItem(value: 'professor', child: Text('Professor')),
                        DropdownMenuItem(value: 'admin', child: Text('Admin')),
                      ],
                      onChanged: (val) => setDialogState(() => currentRole = val!),
                    ),
                    const SizedBox(height: 16),

                    // Change Status
                    DropdownButtonFormField<String>(
                      value: currentStatus,
                      decoration: InputDecoration(
                        labelText: 'Account Status',
                        prefixIcon: const Icon(Icons.power_settings_new),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'active', child: Text('Active (Can Login)')),
                        DropdownMenuItem(value: 'inactive', child: Text('Inactive / Suspended')),
                      ],
                      onChanged: (val) => setDialogState(() => currentStatus = val!),
                    ),
                    const SizedBox(height: 16),

                    // Change Department
                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance.collection('departments').snapshots(),
                      builder: (context, snapshot) {
                        List<String> deptList = ['Not Selected'];
                        if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                          deptList.addAll(snapshot.data!.docs.map((doc) => doc.id).toList());
                        } else {
                         deptList.addAll(['Computer Science', 'Information Security', 'Engineering', 'Business', 'Medicine']);
                        }

                        if (currentDepartment != null && !deptList.contains(currentDepartment)) {
                          deptList.add(currentDepartment!);
                        }

                        return DropdownButtonFormField<String>(
                          value: currentDepartment ?? 'Not Selected',
                          decoration: InputDecoration(
                            labelText: 'Department (Admin Override)',
                            prefixIcon: const Icon(Icons.school_outlined),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          items: deptList.map((dept) {
                            return DropdownMenuItem(value: dept, child: Text(dept));
                          }).toList(),
                          onChanged: (val) {
                            setDialogState(() => currentDepartment = val == 'Not Selected' ? null : val);
                          },
                        );
                      },
                    ),
                    
                    // --- SMART STUDENT FIELDS ---
                    if (currentRole == 'student') ...[
                      const SizedBox(height: 16),
                      TextField(
                        controller: gpaController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: 'GPA Score',
                          prefixIcon: const Icon(Icons.grade_outlined),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 24),
                      
                      // --- NEW: COURSE ENROLLMENT MANAGER ---
                      const Text('Enrolled Courses', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance.collection('enrollments').where('studentId', isEqualTo: userId).snapshots(),
                          builder: (context, enrollmentSnapshot) {
                            if (enrollmentSnapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: Padding(padding: EdgeInsets.all(8.0), child: CircularProgressIndicator()));
                            }
                            if (!enrollmentSnapshot.hasData || enrollmentSnapshot.data!.docs.isEmpty) {
                              return const Padding(
                                padding: EdgeInsets.all(8.0),
                                child: Text('No courses enrolled.', style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic)),
                              );
                            }

                            return Column(
                              children: enrollmentSnapshot.data!.docs.map((doc) {
                                final data = doc.data() as Map<String, dynamic>;
                                final courseName = data['courseName'] ?? 'Unknown Course';
                                final courseId = data['courseId'] ?? '';
                                final enrollmentId = doc.id;

                                return ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                                  dense: true,
                                  title: Text(courseName, style: const TextStyle(fontWeight: FontWeight.w600)),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.remove_circle, color: Colors.red),
                                    tooltip: 'Drop Course',
                                    onPressed: () => _dropCourse(context, enrollmentId, courseId, courseName),
                                  ),
                                );
                              }).toList(),
                            );
                          }
                        ),
                      ),
                    ]
                  ],
                ),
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
                    Map<String, dynamic> updateData = {
                      'role': currentRole,
                      'status': currentStatus,
                      'department': currentDepartment,
                    };

                    if (currentRole == 'student') {
                      double? parsedGpa = double.tryParse(gpaController.text.trim());
                      if (parsedGpa != null) {
                        updateData['gpa'] = parsedGpa;
                      } else if (gpaController.text.trim().isNotEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid GPA number format.'), backgroundColor: Colors.red));
                        return; 
                      }
                    }

                    await FirebaseFirestore.instance.collection('users').doc(userId).update(updateData);
                    
                    if (mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('User updated successfully!'), backgroundColor: Colors.green));
                    }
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
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('users').snapshots(),
        builder: (context, snapshot) {
          
          if (snapshot.hasError) return const Center(child: Text('Error loading users'));
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

          final allUsers = snapshot.data!.docs;

          // --- STATS CALCULATIONS (Based on ALL users) ---
          int studentCount = 0; int profCount = 0; int adminCount = 0; int activeCount = 0;
          for (var doc in allUsers) {
            final data = doc.data() as Map<String, dynamic>;
            if (data['role'] == 'student') studentCount++;
            if (data['role'] == 'professor') profCount++;
            if (data['role'] == 'admin') adminCount++;
            if (data['status'] != 'inactive') activeCount++; 
          }

          // --- FILTER & SEARCH ENGINE ---
          final filteredUsers = allUsers.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final role = data['role'] ?? 'student';
            final name = (data['name'] ?? '').toString().toLowerCase();
            final email = (data['email'] ?? '').toString().toLowerCase();
            final search = searchQuery.toLowerCase();

            if (selectedRole != 'all' && role != selectedRole) return false;
            if (searchQuery.isNotEmpty && !name.contains(search) && !email.contains(search)) return false;

            return true;
          }).toList();

          return Column(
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'User Management',
                                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Manage students, professors, and admins',
                            style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.9)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // --- MAIN CONTENT AREA ---
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 1.5,
                        children: [
                          _buildStatCard(studentCount.toString(), 'Students', Icons.person_add, Colors.blue),
                          _buildStatCard(profCount.toString(), 'Professors', Icons.manage_accounts, Colors.purple),
                          _buildStatCard(adminCount.toString(), 'Admins', Icons.security, Colors.orange),
                          _buildStatCard(activeCount.toString(), 'Active', Icons.check_circle, Colors.green),
                        ],
                      ),
                      const SizedBox(height: 24),

                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
                        ),
                        child: Column(
                          children: [
                            TextField(
                              onChanged: (val) => setState(() => searchQuery = val),
                              decoration: InputDecoration(
                                hintText: 'Search by name or email...',
                                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                                filled: true,
                                fillColor: Colors.grey.shade50,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12)),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: selectedRole,
                                  isExpanded: true,
                                  items: const [
                                    DropdownMenuItem(value: 'all', child: Text('All Roles')),
                                    DropdownMenuItem(value: 'student', child: Text('Students')),
                                    DropdownMenuItem(value: 'professor', child: Text('Professors')),
                                    DropdownMenuItem(value: 'admin', child: Text('Admins')),
                                  ],
                                  onChanged: (value) {
                                    if (value != null) setState(() => selectedRole = value);
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      Text('Filtered Users (${filteredUsers.length})', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
                        ),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            headingTextStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
                            columns: const [
                              DataColumn(label: Text('Name')),
                              DataColumn(label: Text('Department')),
                              DataColumn(label: Text('Role')),
                              DataColumn(label: Text('Status')),
                              DataColumn(label: Text('Actions')),
                            ],
                            rows: filteredUsers.map((doc) {
                              final user = doc.data() as Map<String, dynamic>;
                              final userId = doc.id;
                              final role = user['role'] ?? 'student';
                              final status = user['status'] ?? 'active';
                              
                              return DataRow(
                                cells: [
                                  DataCell(Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(user['name'] ?? 'No Name', style: const TextStyle(fontWeight: FontWeight.w500)),
                                      Text(user['email'] ?? 'No Email', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                                    ],
                                  )),
                                  DataCell(Text(user['department'] ?? 'None', style: TextStyle(color: Colors.grey.shade600, fontSize: 13))),
                                  DataCell(_buildChip(role, _getRoleColor(role))),
                                  DataCell(_buildChip(status, status == 'active' ? Colors.green : Colors.red)),
                                  DataCell(TextButton(
                                    onPressed: () => _showEditUserDialog(userId, user), // Triggers the popup!
                                    child: const Text('Edit'),
                                  )),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }
      ),
    );
  }

  // --- HELPER WIDGETS ---
  Widget _buildStatCard(String value, String label, IconData icon, MaterialColor color) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color.shade500, size: 28),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color.shade700)),
          Text(label, style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
        ],
      ),
    );
  }

  Widget _buildChip(String text, MaterialColor color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(color: color.shade700, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }

  MaterialColor _getRoleColor(String role) {
    switch (role.toLowerCase()) {
      case 'student': return Colors.blue;
      case 'professor': return Colors.purple;
      case 'admin': return Colors.orange;
      default: return Colors.grey;
    }
  }
}