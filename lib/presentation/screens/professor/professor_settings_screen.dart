import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../shared/login_screen.dart';

class ProfessorSettingsScreen extends StatefulWidget {
  const ProfessorSettingsScreen({super.key});

  @override
  State<ProfessorSettingsScreen> createState() => _ProfessorSettingsScreenState();
}

class _ProfessorSettingsScreenState extends State<ProfessorSettingsScreen> {
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
  final String currentUserEmail = FirebaseAuth.instance.currentUser!.email ?? 'No Email';

  bool _isLoading = true;
  bool _isSaving = false;

  // Controllers for the input fields
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _departmentController = TextEditingController();
  final TextEditingController _signatureController = TextEditingController();

  // Local state for the toggles
  bool emailNotifications = true;
  bool studentMessages = true;
  bool attendanceAlerts = true;

  @override
  void initState() {
    super.initState();
    _loadProfessorData();
  }

  // --- FETCH DATA FROM FIREBASE ---
  Future<void> _loadProfessorData() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(currentUserId).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        
        setState(() {
          _nameController.text = data['name'] ?? '';
          _departmentController.text = data['department'] ?? '';
          _signatureController.text = data['signature'] ?? "Dr. ${data['name'] ?? ''}\nProfessor\nMy Campus University";
          
          emailNotifications = data['emailNotifications'] ?? true;
          studentMessages = data['studentMessages'] ?? true;
          attendanceAlerts = data['attendanceAlerts'] ?? true;
        });
      }
    } catch (e) {
      print("Error loading profile: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

// --- SAVE DATA TO FIREBASE ---
  Future<void> _saveSettings() async {
    setState(() => _isSaving = true);
    try {
      final String newName = _nameController.text.trim();

      // 1. Update their Global Firebase Auth Identity
      await FirebaseAuth.instance.currentUser!.updateDisplayName(newName);

      // 2. Update their Firestore Database Document
      await FirebaseFirestore.instance.collection('users').doc(currentUserId).set({
        'name': newName,
        'department': _departmentController.text.trim(),
        'signature': _signatureController.text.trim(),
        'emailNotifications': emailNotifications,
        'studentMessages': studentMessages,
        'attendanceAlerts': attendanceAlerts,
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Settings saved successfully!'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
  @override
  void dispose() {
    _nameController.dispose();
    _departmentController.dispose();
    _signatureController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: Column(
        children: [
          // Premium Gradient Header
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
                            'Settings',
                            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                          ElevatedButton.icon(
                            onPressed: _isSaving ? null : _saveSettings, // Hooked up the save function!
                            icon: _isSaving 
                                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : const Icon(Icons.save, size: 18),
                            label: Text(_isSaving ? 'Saving...' : 'Save'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white.withOpacity(0.2),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Manage your account and preferences',
                        style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.9)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Main Content Area
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  
                  // Profile Information Card
                  _buildSectionCard(
                    title: 'Profile Information',
                    icon: Icons.person_outline,
                    color: Colors.blue,
                    child: Column(
                      children: [
                        _buildInputField('Full Name', _nameController),
                        const SizedBox(height: 16),
                        _buildInputField('Department', _departmentController),
                        const SizedBox(height: 16),
                        // Email is read-only since it's tied to their Firebase Auth account
                        _buildReadOnlyField('University Email', currentUserEmail),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Notification Preferences Card
                  _buildSectionCard(
                    title: 'Notification Preferences',
                    icon: Icons.notifications_none,
                    color: Colors.purple,
                    child: Column(
                      children: [
                        _buildToggleRow('Email Notifications', emailNotifications, (val) => setState(() => emailNotifications = val)),
                        const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider(height: 1)),
                        _buildToggleRow('Student Messages', studentMessages, (val) => setState(() => studentMessages = val)),
                        const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider(height: 1)),
                        _buildToggleRow('Attendance Alerts', attendanceAlerts, (val) => setState(() => attendanceAlerts = val)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Email Signature Card
                  _buildSectionCard(
                    title: 'Email Signature',
                    icon: Icons.mail_outline,
                    color: Colors.orange,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'This signature will be attached to your announcements and emails.',
                          style: TextStyle(fontSize: 13, color: Colors.black54),
                        ),
                        const SizedBox(height: 12),
                        _buildInputField('Signature', _signatureController, maxLines: 5),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Logout Button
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
                        backgroundColor: Colors.red.shade50,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- HELPER WIDGETS ---

  Widget _buildSectionCard({required String title, required IconData icon, required MaterialColor color, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: color.shade50, borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: color.shade700, size: 20),
              ),
              const SizedBox(width: 12),
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  // Updated to use TextEditingController instead of static strings
  Widget _buildInputField(String label, TextEditingController controller, {int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          maxLines: maxLines,
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            filled: true,
            fillColor: Colors.grey.shade50,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blue.shade300, width: 2)),
          ),
        ),
      ],
    );
  }

  // Used for the Email field so they can't accidentally edit their login email
  Widget _buildReadOnlyField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Text(value, style: TextStyle(color: Colors.grey.shade600, fontSize: 15)),
        ),
      ],
    );
  }

  Widget _buildToggleRow(String label, bool value, Function(bool) onChanged) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 15)),
        Switch(
          value: value,
          onChanged: onChanged,
          activeColor: Colors.blue,
        ),
      ],
    );
  }
}