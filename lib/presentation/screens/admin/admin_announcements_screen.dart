import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class AdminAnnouncementsScreen extends StatefulWidget {
  const AdminAnnouncementsScreen({super.key});

  @override
  State<AdminAnnouncementsScreen> createState() => _AdminAnnouncementsScreenState();
}

class _AdminAnnouncementsScreenState extends State<AdminAnnouncementsScreen> {
  bool showCreateForm = false;
  bool _isPublishing = false;

  // --- CONTROLLERS TO CAPTURE INPUT ---
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();
  
  String _selectedAudience = 'All Users';
  String _selectedType = 'Announcement';

  // --- THE FIREBASE PUBLISH ENGINE ---
  Future<void> _publishAdminAnnouncement() async {
    final title = _titleController.text.trim();
    final content = _messageController.text.trim();

    if (title.isEmpty || content.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all fields'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isPublishing = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      final adminName = user?.email?.split('@')[0] ?? 'Admin';

      // Push to the live database!
      await FirebaseFirestore.instance.collection('announcements').add({
        'title': title,
        'content': content,
        'postedBy': 'Admin: $adminName',
        'targetAudience': _selectedAudience,
        'type': _selectedType.toLowerCase(),
        'status': 'published',
        'views': 0, 
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Alert published to all students!'), backgroundColor: Colors.green),
        );
        // Clear the form and close it
        setState(() {
          showCreateForm = false;
          _titleController.clear();
          _messageController.clear();
        });
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isPublishing = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      // Wrap everything in a StreamBuilder to get live data and stats!
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('announcements')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          
          // Calculate Live Stats
          int publishedCount = 0;
          int draftCount = 0; // We will use 0 for now until drafts feature is built
          int totalViews = 0;
          int systemWideCount = 0;
          List<QueryDocumentSnapshot> docs = [];

          if (snapshot.hasData) {
            docs = snapshot.data!.docs;
            publishedCount = docs.length; // Assuming all sent are published for now
            for (var doc in docs) {
              final data = doc.data() as Map<String, dynamic>;
              totalViews += (data['views'] as int?) ?? 0;
              if (data['targetAudience'] == 'All Users') systemWideCount++;
            }
          }

          return Column(
            children: [
              // --- Header Section ---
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
                                'Announcements',
                                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                              ElevatedButton.icon(
                                onPressed: () {
                                  setState(() {
                                    showCreateForm = !showCreateForm;
                                  });
                                },
                                icon: Icon(showCreateForm ? Icons.close : Icons.add, size: 18),
                                label: Text(showCreateForm ? 'Cancel' : 'New'),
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
                            'Create and manage system-wide announcements',
                            style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.9)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // --- Main Content Area ---
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top Stats Grid (NOW LIVE!)
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 1.5,
                        children: [
                          _buildStatCard(publishedCount.toString(), 'Published', Colors.blue),
                          _buildStatCard(draftCount.toString(), 'Drafts', Colors.orange),
                          _buildStatCard(totalViews.toString(), 'Total Views', Colors.green),
                          _buildStatCard(systemWideCount.toString(), 'System-wide', Colors.purple),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Animated Create Form
                      AnimatedCrossFade(
                        firstChild: const SizedBox.shrink(),
                        secondChild: _buildCreateForm(),
                        crossFadeState: showCreateForm ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                        duration: const Duration(milliseconds: 300),
                      ),

                      if (showCreateForm) const SizedBox(height: 24),

                      const Text('All Announcements', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),

                      // --- LIVE ANNOUNCEMENTS LIST ---
                      if (snapshot.connectionState == ConnectionState.waiting)
                        const Center(child: CircularProgressIndicator())
                      else if (docs.isEmpty)
                        const Center(child: Text('No announcements found.', style: TextStyle(color: Colors.grey)))
                      else
                        ...docs.map((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          
                          // Safely format time
                          String timeString = 'Just now';
                          if (data['createdAt'] != null) {
                            timeString = DateFormat('MMM d, yyyy').format((data['createdAt'] as Timestamp).toDate());
                          }

                          // Map Firebase data to UI fields
                          final mappedData = {
                            'title': data['title'] ?? '',
                            'message': data['content'] ?? '',
                            'type': data['type'] ?? 'announcement',
                            'targetAudience': data['targetAudience'] ?? 'All Users',
                            'date': timeString,
                            'status': data['status'] ?? 'published',
                            'views': data['views'] ?? 0,
                          };

                          return _buildAnnouncementCard(mappedData);
                        }),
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

  Widget _buildStatCard(String value, String label, MaterialColor color) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color.shade600)),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
        ],
      ),
    );
  }

  Widget _buildCreateForm() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.blue.shade100, width: 2),
        boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Create New Announcement', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          
          _buildInputField('Title', 'Enter announcement title', _titleController),
          const SizedBox(height: 16),
          
          const Text('Message', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          TextField(
            controller: _messageController,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: 'Enter announcement message',
              filled: true,
              fillColor: Colors.grey.shade50,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
            ),
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(child: _buildDropdownField('Target Audience', ['All Users', 'Students', 'Professors', 'Admins'], _selectedAudience, (val) => setState(() => _selectedAudience = val!))),
              const SizedBox(width: 16),
              Expanded(child: _buildDropdownField('Type', ['Announcement', 'Exam', 'Meeting', 'Achievement'], _selectedType, (val) => setState(() => _selectedType = val!))),
            ],
          ),
          const SizedBox(height: 24),

          Row(
            children: [
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: _isPublishing ? null : _publishAdminAnnouncement,
                  icon: _isPublishing 
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                      : const Icon(Icons.send, size: 18),
                  label: Text(_isPublishing ? 'Publishing...' : 'Publish Now'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 1,
                child: OutlinedButton(
                  onPressed: () {
                     // Draft functionality can go here later!
                     ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Drafts coming soon!')));
                  },
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Draft'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownField(String label, List<String> items, String currentValue, ValueChanged<String?> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: currentValue,
              isExpanded: true,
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

  Widget _buildInputField(String label, String hint, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: Colors.grey.shade50,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
          ),
        ),
      ],
    );
  }

  Widget _buildAnnouncementCard(Map<String, dynamic> announcement) {
    Color typeColor;
    IconData typeIcon;

    // Dynamically set the color and icon based on the dropdown selection
    switch (announcement['type'].toString().toLowerCase()) {
      case 'exam': 
        typeColor = Colors.orange; 
        typeIcon = Icons.menu_book;
        break;
      case 'meeting': 
        typeColor = Colors.purple; 
        typeIcon = Icons.calendar_month;
        break;
      case 'achievement': 
        typeColor = Colors.green; 
        typeIcon = Icons.emoji_events;
        break;
      default: 
        typeColor = Colors.blue;
        typeIcon = Icons.info_outline;
    }

    bool isPublished = announcement['status'] == 'published';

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
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: typeColor.withOpacity(0.1), borderRadius: BorderRadius.circular(16)),
                child: Icon(typeIcon, color: typeColor, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(announcement['title'], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: isPublished ? Colors.green.shade50 : Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            announcement['status'].toString().toUpperCase(),
                            style: TextStyle(
                              color: isPublished ? Colors.green.shade700 : Colors.orange.shade700,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(announcement['message'], style: TextStyle(color: Colors.grey.shade700, fontSize: 14)),
                  ],
                ),
              ),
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
                child: Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    _buildMetaText('Target: ${announcement['targetAudience']}'),
                    _buildMetaText('Posted: ${announcement['date']}'),
                    _buildMetaText('${announcement['views']} views'),
                  ],
                ),
              ),
              Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.edit_outlined, color: Colors.grey.shade600, size: 20),
                    onPressed: () {},
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(4),
                  ),
                  IconButton(
                    icon: Icon(Icons.bar_chart, color: Colors.grey.shade600, size: 20),
                    onPressed: () {},
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(4),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetaText(String text) {
    return Text(text, style: TextStyle(color: Colors.grey.shade500, fontSize: 12));
  }
}