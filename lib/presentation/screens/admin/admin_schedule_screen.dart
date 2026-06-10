import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminScheduleScreen extends StatefulWidget {
  const AdminScheduleScreen({super.key});

  @override
  State<AdminScheduleScreen> createState() => _AdminScheduleScreenState();
}

class _AdminScheduleScreenState extends State<AdminScheduleScreen> {
  String selectedDay = 'Monday';
  final List<String> days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];

  // --- ADD / EDIT COURSE POPUP ---
  Future<void> _showCourseDialog({String? docId, Map<String, dynamic>? existingData}) async {
    final nameController = TextEditingController(text: existingData?['name'] ?? '');
    final timeController = TextEditingController(text: existingData?['time'] ?? '09:00 - 10:30');
    final roomController = TextEditingController(text: existingData?['room'] ?? '');
    final profController = TextEditingController(text: existingData?['professorName'] ?? '');
    String selectedDialogDay = existingData?['day'] ?? selectedDay;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text(docId == null ? 'Add Course' : 'Edit Course', style: const TextStyle(fontWeight: FontWeight.bold)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: 'Course Name (e.g. CS101)', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: selectedDialogDay,
                      decoration: const InputDecoration(labelText: 'Day', border: OutlineInputBorder()),
                      items: days.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                      onChanged: (val) => setDialogState(() => selectedDialogDay = val!),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: timeController,
                      decoration: const InputDecoration(labelText: 'Time (e.g. 09:00 - 10:30)', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: roomController,
                      decoration: const InputDecoration(labelText: 'Room (e.g. A101)', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: profController,
                      decoration: const InputDecoration(labelText: 'Professor Name', border: OutlineInputBorder()),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                  onPressed: () async {
                    final data = {
                      'name': nameController.text.trim(),
                      'day': selectedDialogDay,
                      'time': timeController.text.trim(),
                      'room': roomController.text.trim().toUpperCase(),
                      'professorName': profController.text.trim(),
                    };

                    if (docId == null) {
                      await FirebaseFirestore.instance.collection('courses').add(data);
                    } else {
                      await FirebaseFirestore.instance.collection('courses').doc(docId).update(data);
                    }

                    if (mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(docId == null ? 'Course Added!' : 'Course Updated!'), backgroundColor: Colors.green));
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // --- DELETE COURSE FUNCTION ---
  Future<void> _deleteCourse(String docId) async {
    bool confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Course?'),
        content: const Text('Are you sure you want to remove this course from the schedule?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    ) ?? false;

    if (confirm) {
      await FirebaseFirestore.instance.collection('courses').doc(docId).delete();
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
                          const Text(
                            'Schedule',
                            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                          ElevatedButton.icon(
                            onPressed: () => _showCourseDialog(), // TRIGGERS ADD POPUP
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
                      Text(
                        'Manage class schedules and rooms',
                        style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.9)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Main Content Area (Wrapped in StreamBuilder)
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('courses').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('No courses found in database.', style: TextStyle(color: Colors.grey, fontSize: 16)),
                        const SizedBox(height: 16),
                        ElevatedButton(onPressed: () => _showCourseDialog(), child: const Text('Add First Course')),
                      ],
                    ),
                  );
                }

                // --- 1. PROCESS THE LIVE DATA ---
                List<Map<String, dynamic>> currentDayClasses = [];
                Map<String, int> roomCounts = {};
                int totalClassesWeek = snapshot.data!.docs.length;

                for (var doc in snapshot.data!.docs) {
                  final data = doc.data() as Map<String, dynamic>;
                  final String docId = doc.id;
                  final String day = data['day'] ?? 'Monday';
                  final String room = data['room'] ?? 'TBA';

                  // Group for the selected day
                  if (day == selectedDay) {
                    currentDayClasses.add({'id': docId, ...data});
                  }

                  // Count room utilization (total classes per week in this room)
                  if (room != 'TBA' && room.isNotEmpty) {
                    roomCounts[room] = (roomCounts[room] ?? 0) + 1;
                  }
                }

                // Sort today's classes by time
                currentDayClasses.sort((a, b) => (a['time'] ?? '').compareTo(b['time'] ?? ''));

                // Calculate utilization percentages (Assuming 20 classes a week is 100% capacity for a room)
                List<Map<String, dynamic>> roomUtilization = [];
                double totalUtilizationSum = 0;

                roomCounts.forEach((roomName, count) {
                  int percent = ((count / 20.0) * 100).clamp(0, 100).toInt();
                  totalUtilizationSum += percent;
                  roomUtilization.add({'room': roomName, 'utilization': percent, 'classes': count});
                });

                // Sort rooms by utilization (highest first)
                roomUtilization.sort((a, b) => b['utilization'].compareTo(a['utilization']));

                int activeRooms = roomCounts.keys.length;
                String avgUtilization = activeRooms > 0 ? '${(totalUtilizationSum / activeRooms).toInt()}%' : '0%';

                return SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Day Selector
                      Container(
                        margin: const EdgeInsets.only(top: 24),
                        height: 50,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          itemCount: days.length,
                          itemBuilder: (context, index) {
                            final day = days[index];
                            final isSelected = selectedDay == day;
                            return GestureDetector(
                              onTap: () => setState(() => selectedDay = day),
                              child: Container(
                                margin: const EdgeInsets.only(right: 12),
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                decoration: BoxDecoration(
                                  color: isSelected ? Colors.blue : Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: isSelected ? Colors.blue : Colors.grey.shade200),
                                  boxShadow: isSelected ? [BoxShadow(color: Colors.blue.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))] : [],
                                ),
                                child: Center(
                                  child: Text(
                                    day,
                                    style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? Colors.white : Colors.black87),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      // Schedule List
                      Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('$selectedDay Schedule (${currentDayClasses.length})', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 16),
                            
                            if (currentDayClasses.isEmpty)
                              Container(
                                padding: const EdgeInsets.all(24),
                                width: double.infinity,
                                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
                                child: const Center(child: Text('No classes scheduled for this day.', style: TextStyle(color: Colors.grey))),
                              )
                            else
                              ...currentDayClasses.map((item) => _buildScheduleCard(item)),
                            
                            const SizedBox(height: 32),
                            const Text('Room Utilization', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 16),
                            
                            if (roomUtilization.isEmpty)
                              const Text('No rooms assigned yet.', style: TextStyle(color: Colors.grey))
                            else
                              ...roomUtilization.map((room) => _buildRoomUtilizationCard(room)),
                            
                            const SizedBox(height: 32),
                            const Text('Quick Stats', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 16),
                            
                            // Live Quick Stats Card
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
                              ),
                              child: Column(
                                children: [
                                  _buildStatRow('Total Classes/Week', totalClassesWeek.toString()),
                                  const Divider(height: 24),
                                  _buildStatRow('Active Rooms', activeRooms.toString()),
                                  const Divider(height: 24),
                                  _buildStatRow('Avg Utilization', avgUtilization),
                                ],
                              ),
                            ),
                            const SizedBox(height: 32),
                          ],
                        ),
                      ),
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

  Widget _buildScheduleCard(Map<String, dynamic> item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.access_time, size: 16, color: Colors.grey.shade500),
                    const SizedBox(width: 8),
                    Text(item['time'] ?? 'TBA', style: const TextStyle(fontWeight: FontWeight.w500)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(item['name'] ?? 'Unnamed Course', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.location_on_outlined, size: 14, color: Colors.grey.shade600),
                    const SizedBox(width: 4),
                    Text(item['room'] ?? 'TBA', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                    const SizedBox(width: 8),
                    Text('•', style: TextStyle(color: Colors.grey.shade400)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(item['professorName'] ?? 'TBA', style: TextStyle(color: Colors.grey.shade600, fontSize: 13), overflow: TextOverflow.ellipsis),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Column(
            children: [
              IconButton(
                icon: Icon(Icons.edit_outlined, color: Colors.grey.shade600, size: 20),
                onPressed: () => _showCourseDialog(docId: item['id'], existingData: item),
                visualDensity: VisualDensity.compact,
              ),
              IconButton(
                icon: Icon(Icons.delete_outline, color: Colors.red.shade400, size: 20),
                onPressed: () => _deleteCourse(item['id']),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRoomUtilizationCard(Map<String, dynamic> room) {
    final int utilization = room['utilization'];
    
    Color getUtilizationColor() {
      if (utilization >= 85) return Colors.red;
      if (utilization >= 70) return Colors.orange;
      return Colors.green;
    }

    final Color statusColor = getUtilizationColor();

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
            children: [
              Text(room['room'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              Text(
                '$utilization%',
                style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: utilization / 100,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(statusColor),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 8),
          Text('${room['classes']} classes/week', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      ],
    );
  }
}