import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminCoursesScreen extends StatefulWidget {
  const AdminCoursesScreen({super.key});

  @override
  State<AdminCoursesScreen> createState() => _AdminCoursesScreenState();
}

class _AdminCoursesScreenState extends State<AdminCoursesScreen> {
  String selectedDepartment = 'All Departments';

  // --- FORM CONTROLLERS ---
  final _codeController = TextEditingController();
  final _nameController = TextEditingController();
  final _creditsController = TextEditingController();
  final _scheduleController = TextEditingController();
  bool _isUploading = false;

  // --- DROPDOWN VARIABLES ---
  List<DocumentSnapshot> _availableProfessors = [];
  String? _selectedProfessorId;
  String? _selectedProfessorName;
  String? _selectedFormDepartment; // NEW: Holds the department picked in the form

  @override
  void initState() {
    super.initState();
    _fetchProfessors(); // Load the professors as soon as the screen opens!
  }

  // Gets everyone with the role "professor" from the users database
  Future<void> _fetchProfessors() async {
    final snapshot = await FirebaseFirestore.instance.collection('users').get();
    setState(() {
      _availableProfessors = snapshot.docs.where((doc) {
        final data = doc.data(); 
        return (data['role'] ?? '').toString().toLowerCase() == 'professor';
      }).toList();
    });
  }
  
  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _creditsController.dispose();
    _scheduleController.dispose();
    super.dispose();
  }

  // --- THE UPLOAD ENGINE ---
  Future<void> _uploadNewCourse() async {
    if (_codeController.text.trim().isEmpty || _nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Code and Name are required'), backgroundColor: Colors.orange));
      return;
    }
    
    // Validate that they actually picked a department!
    if (_selectedFormDepartment == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a Department'), backgroundColor: Colors.orange));
      return;
    }

    setState(() => _isUploading = true);

    try {
      final code = _codeController.text.trim().toUpperCase();
      final courseRef = FirebaseFirestore.instance.collection('courses').doc(code);

      final docSnapshot = await courseRef.get();
      if (docSnapshot.exists) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Course code already exists!'), backgroundColor: Colors.red));
        return;
      }

      // Save the new course to the Live Database
      await courseRef.set({
        'code': code,
        'name': _nameController.text.trim(),
        'credits': int.tryParse(_creditsController.text.trim()) ?? 3,
        'department': _selectedFormDepartment, // Uses the Dropdown value
        'schedule': _scheduleController.text.trim().isNotEmpty ? _scheduleController.text.trim() : 'TBD',
        'professor': _selectedProfessorName ?? 'Unassigned',
        'professorId': _selectedProfessorId ?? '',
        'students': 0, 
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        Navigator.pop(context); // Close the form
        _codeController.clear();
        _nameController.clear();
        _creditsController.clear();
        _scheduleController.clear();
        setState(() {
          _selectedProfessorId = null;
          _selectedProfessorName = null;
          _selectedFormDepartment = null; // Reset the form
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Course Added!'), backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  // --- ASSIGN PROFESSOR DIALOG (For existing courses) ---
  void _showAssignProfessorDialog(String courseId, String currentProfId) {
    String? tempSelectedProfId = currentProfId.isEmpty ? null : currentProfId;
    String? tempSelectedProfName;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('Assign Professor', style: TextStyle(fontWeight: FontWeight.bold)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Select a professor to teach this course:'),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(12)),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: tempSelectedProfId,
                        hint: const Text('Select Professor'),
                        isExpanded: true,
                        items: _availableProfessors.map((profDoc) {
                          final data = profDoc.data() as Map<String, dynamic>;
                          final name = 'Prof. ${data['email']?.toString().split('@')[0] ?? 'Unknown'}';
                          return DropdownMenuItem<String>(value: profDoc.id, child: Text(name));
                        }).toList(),
                        onChanged: (val) {
                          setStateDialog(() {
                            tempSelectedProfId = val;
                            final profData = _availableProfessors.firstWhere((p) => p.id == val).data() as Map<String, dynamic>;
                            tempSelectedProfName = 'Prof. ${profData['email']?.toString().split('@')[0]}';
                          });
                        },
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: Colors.grey))),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                  onPressed: () async {
                    if (tempSelectedProfId != null) {
                      await FirebaseFirestore.instance.collection('courses').doc(courseId).update({
                        'professorId': tempSelectedProfId,
                        'professor': tempSelectedProfName,
                      });
                      if (mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Professor Assigned!'), backgroundColor: Colors.green));
                      }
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

  // --- THE SLIDING BOTTOM FORM ---
  void _showAddCourseForm() {
    // Reset selections before opening
    _selectedProfessorId = null;
    _selectedProfessorName = null;
    _selectedFormDepartment = null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder( 
        builder: (context, setSheetState) {
          return Container(
            decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
            padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 24, right: 24, top: 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Create New Course', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: _buildTextField(_codeController, 'Code (CS101)')),
                      const SizedBox(width: 16),
                      Expanded(child: _buildTextField(_creditsController, 'Credits', isNumber: true)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(_nameController, 'Full Course Name'),
                  const SizedBox(height: 16),
                  
                  // --- NEW: LIVE DEPARTMENT DROPDOWN ---
                  const Text('Department', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('departments').snapshots(),
                    builder: (context, snapshot) {
                      List<String> deptList = ['Computer Science', 'Information Security', 'Engineering', 'Business', 'Medicine'];
                      if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                        deptList = snapshot.data!.docs.map((doc) => doc.id).toList();
                      }

                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(color: Colors.grey.shade50, border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(12)),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedFormDepartment,
                            hint: const Text('Select a Department...'),
                            isExpanded: true,
                            items: deptList.map((dept) {
                              return DropdownMenuItem<String>(value: dept, child: Text(dept));
                            }).toList(),
                            onChanged: (val) {
                              setSheetState(() {
                                _selectedFormDepartment = val;
                              });
                            },
                          ),
                        ),
                      );
                    }
                  ),
                  
                  const SizedBox(height: 16),
                  _buildTextField(_scheduleController, 'Schedule (e.g. Mon, Wed 9:00)'),
                  const SizedBox(height: 16),
                  
                  // Professor Dropdown
                  const Text('Assign Professor (Optional)', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(color: Colors.grey.shade50, border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(12)),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedProfessorId,
                        hint: const Text('Select a Teacher...'),
                        isExpanded: true,
                        items: _availableProfessors.map((profDoc) {
                          final data = profDoc.data() as Map<String, dynamic>;
                          final name = 'Prof. ${data['email']?.toString().split('@')[0] ?? 'Unknown'}';
                          return DropdownMenuItem<String>(value: profDoc.id, child: Text(name));
                        }).toList(),
                        onChanged: (val) {
                          setSheetState(() {
                            _selectedProfessorId = val;
                            final profData = _availableProfessors.firstWhere((p) => p.id == val).data() as Map<String, dynamic>;
                            _selectedProfessorName = 'Prof. ${profData['email']?.toString().split('@')[0]}';
                          });
                        },
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade800,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _isUploading ? null : _uploadNewCourse,
                      child: _isUploading
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('Save Course', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          );
        }
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, {bool isNumber = false}) {
    return TextField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      textCapitalization: label.contains('Code') ? TextCapitalization.characters : TextCapitalization.words,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
      ),
    );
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text(
                              'Course Management', 
                              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8), 
                          ElevatedButton.icon(
                            onPressed: _showAddCourseForm, 
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Add'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white.withOpacity(0.2),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text('Manage all university courses', style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.9))),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // --- LIVE STREAMBUILDER CONNECTION ---
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('courses').orderBy('createdAt', descending: true).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                // Process live data safely
                List<Map<String, dynamic>> liveCourses = [];
                List<String> docIds = []; 
                if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                  liveCourses = snapshot.data!.docs.map((doc) => doc.data() as Map<String, dynamic>).toList();
                  docIds = snapshot.data!.docs.map((doc) => doc.id).toList();
                }

                // Apply Department Filter
                List<Map<String, dynamic>> filteredCourses = liveCourses;
                List<String> filteredDocIds = docIds;
                
                if (selectedDepartment != 'All Departments') {
                  filteredCourses = [];
                  filteredDocIds = [];
                  for(int i = 0; i < liveCourses.length; i++) {
                    if (liveCourses[i]['department'] == selectedDepartment) {
                      filteredCourses.add(liveCourses[i]);
                      filteredDocIds.add(docIds[i]);
                    }
                  }
                }

                // Extract unique departments for dropdown dynamically
                final List<String> departments = ['All Departments', ...liveCourses.map((c) => c['department']?.toString() ?? 'General').toSet()];
                
                // Calculate live stats
                final totalStudents = liveCourses.fold<int>(0, (sum, course) => sum + ((course['students'] ?? 0) as int));
                final activeCourses = liveCourses.where((c) => c['status'] == 'active').length;
                final uniqueDepartments = departments.length - 1;

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top Stats Grid
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 1.5,
                        children: [
                          _buildStatCard(liveCourses.length.toString(), 'Total Courses', Icons.menu_book, Colors.blue),
                          _buildStatCard(totalStudents.toString(), 'Enrolled Students', Icons.people, Colors.purple),
                          _buildStatCard(uniqueDepartments.toString(), 'Departments', Icons.domain, Colors.orange),
                          _buildStatCard(activeCourses.toString(), 'Active Courses', Icons.check_circle, Colors.green),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Search and Filter Card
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
                              decoration: InputDecoration(
                                hintText: 'Search courses...',
                                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                                filled: true,
                                fillColor: Colors.grey.shade50,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12)),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: departments.contains(selectedDepartment) ? selectedDepartment : 'All Departments',
                                  isExpanded: true,
                                  items: departments.map((String dept) {
                                    return DropdownMenuItem<String>(value: dept, child: Text(dept));
                                  }).toList(),
                                  onChanged: (String? newValue) {
                                    if (newValue != null) setState(() => selectedDepartment = newValue);
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Course List
                      const Text('All Courses', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      
                      if (filteredCourses.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32.0),
                            child: Text('No courses found.', style: TextStyle(color: Colors.grey, fontSize: 16)),
                          ),
                        )
                      else
                        for (int i = 0; i < filteredCourses.length; i++)
                           _buildCourseCard(filteredCourses[i], filteredDocIds[i]),
                    ],
                  ),
                );
              }
            ),
          ),
        ],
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

  Widget _buildCourseCard(Map<String, dynamic> course, String documentId) {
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
                    Text(course['name'] ?? 'Unknown', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
                          child: Text(course['code'] ?? 'N/A', style: TextStyle(color: Colors.grey.shade700, fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(20)),
                          child: Text(
                            (course['status'] ?? 'active').toString().toUpperCase(),
                            style: TextStyle(color: Colors.green.shade700, fontSize: 11, fontWeight: FontWeight.bold),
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
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _buildInfoChip(Icons.people_outline, '${course['students'] ?? 0} students'),
              _buildInfoChip(Icons.menu_book_outlined, '${course['credits'] ?? 0} credits'),
              _buildInfoChip(Icons.calendar_month, course['schedule'] ?? 'TBD'),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(TextSpan(
                      children: [
                        TextSpan(text: 'Professor: ', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                        TextSpan(text: course['professor'] ?? 'Unassigned', style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                      ],
                    )),
                    const SizedBox(height: 4),
                    Text.rich(TextSpan(
                      children: [
                        TextSpan(text: 'Department: ', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                        TextSpan(text: course['department'] ?? 'General', style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                      ],
                    )),
                  ],
                ),
              ),
              Row(
                children: [
                  TextButton(
                    onPressed: () {},
                    child: Text('View', style: TextStyle(color: Colors.grey.shade600)),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      _showAssignProfessorDialog(documentId, course['professorId'] ?? '');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade50,
                      foregroundColor: Colors.blue.shade700,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Assign Prof'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade500),
        const SizedBox(width: 6),
        Text(text, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
      ],
    );
  }
}