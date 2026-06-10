import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  // State variables for the Custom Report Generator
  String selectedType = 'Attendance';
  String selectedPeriod = 'This Month';
  String selectedDepartment = 'All Departments';

  final List<Map<String, dynamic>> reportCategories = [
    {'name': 'Attendance', 'icon': Icons.analytics, 'color': Colors.blue},
    {'name': 'Enrollment', 'icon': Icons.pie_chart, 'color': Colors.purple},
    {'name': 'Performance', 'icon': Icons.trending_up, 'color': Colors.green},
    {'name': 'Finance', 'icon': Icons.account_balance_wallet, 'color': Colors.orange}
  ];

  // --- GENERATE REPORT FUNCTION ---
  Future<void> _generateReport() async {
    try {
      await FirebaseFirestore.instance.collection('reports').add({
        'title': '$selectedType Report',
        'type': selectedType,
        'period': selectedPeriod,
        'department': selectedDepartment,
        'generatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Report generated successfully!'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error generating report: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    String todayDate = DateTime.now().toString().split(' ')[0];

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
                // No back button here since this is a bottom nav tab!
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Reports & Analytics',
                            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                          ElevatedButton.icon(
                            onPressed: () {},
                            icon: const Icon(Icons.download, size: 18),
                            label: const Text('Export All'),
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
                      Text(
                        'View and generate system reports',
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
                  const Text('Live Metrics', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  
                  // --- LIVE METRICS GRID ---
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.3,
                    children: [
                      // Metric 1: Overall Attendance %
                      _buildLiveMetricCard(
                        title: 'Overall Attendance',
                        stream: FirebaseFirestore.instance.collection('attendance').snapshots(),
                        icon: Icons.check_circle,
                        color: Colors.green,
                        calculator: (docs) {
                          if (docs.isEmpty) return '0%';
                          int presentCount = docs.where((doc) => (doc.data() as Map<String, dynamic>)['status'] == 'present').length;
                          return '${((presentCount / docs.length) * 100).toStringAsFixed(1)}%';
                        },
                      ),
                      // Metric 2: Today's Check-ins
                      _buildLiveMetricCard(
                        title: 'Today\'s Check-ins',
                        stream: FirebaseFirestore.instance.collection('attendance').where('date', isEqualTo: todayDate).snapshots(),
                        icon: Icons.today,
                        color: Colors.blue,
                        calculator: (docs) => docs.length.toString(),
                      ),
                      // Metric 3: Total Enrolled Students
                      _buildLiveMetricCard(
                        title: 'Total Students',
                        stream: FirebaseFirestore.instance.collection('users').where('role', isEqualTo: 'student').snapshots(),
                        icon: Icons.people,
                        color: Colors.purple,
                        calculator: (docs) => docs.length.toString(),
                      ),
                      // Metric 4: Active Courses
                      _buildLiveMetricCard(
                        title: 'Active Courses',
                        stream: FirebaseFirestore.instance.collection('courses').snapshots(),
                        icon: Icons.menu_book,
                        color: Colors.orange,
                        calculator: (docs) => docs.length.toString(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  const Text('Report Categories', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  
                  // Report Categories Grid
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.1,
                    children: reportCategories.map((cat) => _buildCategoryCard(cat)).toList(),
                  ),
                  const SizedBox(height: 32),

                  // --- LIVE RECENT REPORTS FROM FIREBASE ---
                  const Text('Recent Reports', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('reports').orderBy('generatedAt', descending: true).limit(5).snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                          child: const Center(child: Text('No reports generated yet.', style: TextStyle(color: Colors.grey))),
                        );
                      }

                      return Column(
                        children: snapshot.data!.docs.map((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          return _buildRecentReportCard(data);
                        }).toList(),
                      );
                    },
                  ),
                  const SizedBox(height: 32),

                  // --- CUSTOM REPORT GENERATOR ---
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
                        const Text('Custom Report Generator', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 20),
                        
                        _buildDropdownField('Report Type', selectedType, ['Attendance', 'Enrollment', 'Performance', 'Finance'], (val) => setState(() => selectedType = val!)),
                        const SizedBox(height: 16),
                        
                        _buildDropdownField('Time Period', selectedPeriod, ['This Month', 'Last Month', 'This Semester', 'Custom Range'], (val) => setState(() => selectedPeriod = val!)),
                        const SizedBox(height: 16),
                        
                        _buildDropdownField('Department', selectedDepartment, ['All Departments', 'Computer Science', 'Engineering', 'Business'], (val) => setState(() => selectedDepartment = val!)),
                        const SizedBox(height: 24),
                        
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _generateReport, // Hooked up!
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text('Generate Custom Report', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- HELPER WIDGETS ---

  // Custom widget to fetch isolated metrics cleanly
  Widget _buildLiveMetricCard({required String title, required Stream<QuerySnapshot> stream, required String Function(List<QueryDocumentSnapshot>) calculator, required IconData icon, required MaterialColor color}) {
    return StreamBuilder<QuerySnapshot>(
      stream: stream,
      builder: (context, snapshot) {
        String value = '--';
        if (snapshot.hasData) {
          value = calculator(snapshot.data!.docs);
        }

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: Text(title, style: TextStyle(color: Colors.grey.shade600, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis)),
                  Icon(icon, size: 16, color: color.shade400),
                ],
              ),
              const SizedBox(height: 8),
              snapshot.connectionState == ConnectionState.waiting
                  ? SizedBox(height: 24, width: 24, child: CircularProgressIndicator(strokeWidth: 2, color: color.shade400))
                  : Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            ],
          ),
        );
      }
    );
  }

  Widget _buildCategoryCard(Map<String, dynamic> category) {
    MaterialColor color = category['color'];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(color: color.shade50, borderRadius: BorderRadius.circular(16)),
            child: Icon(category['icon'], color: color.shade500, size: 24),
          ),
          const SizedBox(height: 12),
          Text(category['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildRecentReportCard(Map<String, dynamic> report) {
    // Safely format the timestamp
    String dateGenerated = 'Processing...';
    if (report['generatedAt'] != null) {
      DateTime dt = (report['generatedAt'] as Timestamp).toDate();
      dateGenerated = '${dt.month}/${dt.day}/${dt.year}';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(report['title'] ?? 'Untitled Report', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(6)),
                child: Text(report['type'] ?? 'General', style: TextStyle(color: Colors.grey.shade700, fontSize: 11)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text('Period: ${report['period'] ?? 'N/A'}', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
          const SizedBox(height: 4),
          Text('Generated: $dateGenerated', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {},
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    side: BorderSide(color: Colors.grey.shade300),
                  ),
                  child: Text('View', style: TextStyle(color: Colors.grey.shade700)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.download, size: 16),
                  label: const Text('Download'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade50,
                    foregroundColor: Colors.blue.shade700,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownField(String label, String value, List<String> items, Function(String?) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
              items: items.map((String item) {
                return DropdownMenuItem<String>(value: item, child: Text(item, style: const TextStyle(fontSize: 14)));
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}