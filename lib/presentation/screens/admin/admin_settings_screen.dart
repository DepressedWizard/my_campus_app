import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../shared/login_screen.dart';

class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  bool _isLoading = true;
  bool _isSaving = false;

  // --- 1. STATE MANAGERS ---
  // Text Fields
  final Map<String, TextEditingController> _textControllers = {
    'University Name': TextEditingController(text: 'Cairo Higher Institute'),
    'Academic Year': TextEditingController(text: '2025-2026'),
    'Semester': TextEditingController(text: 'Spring 2026'),
    'Session Timeout (minutes)': TextEditingController(text: '30'),
    'Password Expiry (days)': TextEditingController(text: '90'),
    'Login Attempts Before Lockout': TextEditingController(text: '5'),
    'Data Retention (months)': TextEditingController(text: '36'),
    'SMTP Server': TextEditingController(text: 'smtp.university.edu'),
    'SMTP Port': TextEditingController(text: '587'),
    'From Email': TextEditingController(text: 'noreply@chi.edu.eg'),
  };

  // Toggle Switches
  final Map<String, bool> _toggleStates = {
    'Email Notifications': true,
    'SMS Notifications': false,
    'Push Notifications': true,
    'Daily Digest': true,
    'Two-Factor Authentication': true,
    'Auto-Backup': true,
    'Compress Backups': true,
  };

  // Dropdown Menus
  final Map<String, String> _selectStates = {
    'Timezone': 'UTC+2 (Eastern European Time)',
    'Backup Frequency': 'Daily',
  };

  // Dropdown Options
  final Map<String, List<String>> _dropdownOptions = {
    'Timezone': ['UTC+2 (Eastern European Time)', 'UTC', 'GMT', 'EST', 'PST'],
    'Backup Frequency': ['Hourly', 'Daily', 'Weekly', 'Monthly'],
  };

  @override
  void initState() {
    super.initState();
    _loadSystemSettings();
  }

  @override
  void dispose() {
    // Clean up all controllers when leaving the screen to prevent memory leaks
    for (var controller in _textControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  // --- 2. FETCH FROM FIREBASE ---
  Future<void> _loadSystemSettings() async {
    try {
      // We save this in a central "settings" collection, not a specific user doc!
      final doc = await FirebaseFirestore.instance.collection('settings').doc('system_settings').get();
      
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        setState(() {
          // Update Text Controllers
          _textControllers.forEach((key, controller) {
            if (data.containsKey(key)) controller.text = data[key].toString();
          });
          // Update Toggles
          _toggleStates.keys.forEach((key) {
            if (data.containsKey(key)) _toggleStates[key] = data[key] as bool;
          });
          // Update Dropdowns
          _selectStates.keys.forEach((key) {
            if (data.containsKey(key)) _selectStates[key] = data[key].toString();
          });
        });
      }
    } catch (e) {
      print("Error loading settings: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // --- 3. SAVE TO FIREBASE ---
  Future<void> _saveAllSettings() async {
    setState(() => _isSaving = true);
    try {
      // Gather all the data into one massive Map
      Map<String, dynamic> dataToSave = {};
      dataToSave.addAll(_toggleStates);
      dataToSave.addAll(_selectStates);
      _textControllers.forEach((key, controller) {
        dataToSave[key] = controller.text.trim();
      });

      // Push it to the global settings document
      await FirebaseFirestore.instance.collection('settings').doc('system_settings').set(dataToSave, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('System Settings saved globally!'), backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error saving: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    // The UI map structure
    final List<Map<String, dynamic>> settingSections = [
      {
        'title': 'General Settings',
        'icon': Icons.public,
        'settings': [
          {'label': 'University Name', 'type': 'text'},
          {'label': 'Academic Year', 'type': 'text'},
          {'label': 'Semester', 'type': 'text'},
          {'label': 'Timezone', 'type': 'select'}
        ]
      },
      {
        'title': 'Notification Settings',
        'icon': Icons.notifications,
        'settings': [
          {'label': 'Email Notifications', 'type': 'toggle'},
          {'label': 'SMS Notifications', 'type': 'toggle'},
          {'label': 'Push Notifications', 'type': 'toggle'},
          {'label': 'Daily Digest', 'type': 'toggle'}
        ]
      },
      {
        'title': 'Security Settings',
        'icon': Icons.security,
        'settings': [
          {'label': 'Two-Factor Authentication', 'type': 'toggle'},
          {'label': 'Session Timeout (minutes)', 'type': 'number'},
          {'label': 'Password Expiry (days)', 'type': 'number'},
          {'label': 'Login Attempts Before Lockout', 'type': 'number'}
        ]
      },
      {
        'title': 'Database Settings',
        'icon': Icons.storage,
        'settings': [
          {'label': 'Backup Frequency', 'type': 'select'},
          {'label': 'Data Retention (months)', 'type': 'number'},
          {'label': 'Auto-Backup', 'type': 'toggle'},
          {'label': 'Compress Backups', 'type': 'toggle'}
        ]
      }
    ];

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
          
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'System Settings',
                            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                          ElevatedButton.icon(
                            onPressed: _isSaving ? null : _saveAllSettings, // Hooked up save!
                            icon: _isSaving
                                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : const Icon(Icons.save, size: 18),
                            label: Text(_isSaving ? 'Saving...' : 'Save All'),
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
                        'Configure system-wide settings and preferences',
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
                  // Top Stats Grid
                  Row(
                    children: [
                      Expanded(child: _buildStatCard('Secure', 'System Status', Icons.security, Colors.green)),
                      const SizedBox(width: 16),
                      Expanded(child: _buildStatCard('98.2%', 'Database Health', Icons.storage, Colors.blue)),
                      const SizedBox(width: 16),
                      Expanded(child: _buildStatCard('1,247', 'Active Sessions', Icons.notifications, Colors.purple)),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Dynamic Settings Sections
                  ...settingSections.map((section) => _buildSettingsSection(section)),

                  // Email Configuration Card
                  _buildSectionCard(
                    title: 'Email Configuration',
                    icon: Icons.mail,
                    color: Colors.blue,
                    child: Column(
                      children: [
                        _buildInputField('SMTP Server', _textControllers['SMTP Server']!),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(child: _buildInputField('SMTP Port', _textControllers['SMTP Port']!, isNumber: true)),
                            const SizedBox(width: 16),
                            Expanded(child: _buildInputField('From Email', _textControllers['From Email']!)),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Test email sent!')));
                            },
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text('Test Email Configuration'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Danger Zone Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.red.shade100),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(color: Colors.red.shade100, borderRadius: BorderRadius.circular(12)),
                              child: Icon(Icons.lock, color: Colors.red.shade700, size: 20),
                            ),
                            const SizedBox(width: 12),
                            const Text('Danger Zone', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildDangerAction('Reset All Settings', 'Restore default system settings', 'Reset'),
                        const Divider(height: 24),
                        _buildDangerAction('Clear All Cache', 'Remove all cached data', 'Clear'),
                        const Divider(height: 24),
                        _buildDangerAction('System Maintenance Mode', 'Enable maintenance mode for all users', 'Enable'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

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
                      label: const Text('Logout Admin', style: TextStyle(color: Colors.red, fontSize: 16)),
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

  Widget _buildStatCard(String value, String label, IconData icon, MaterialColor color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Icon(icon, color: color.shade500, size: 24),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color.shade700)),
          Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade600), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildSettingsSection(Map<String, dynamic> section) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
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
                decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(12)),
                child: Icon(section['icon'], color: Colors.blue.shade700, size: 20),
              ),
              const SizedBox(width: 12),
              Text(section['title'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 16),
          ...List.generate(section['settings'].length, (index) {
            final setting = section['settings'][index];
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text(setting['label'], style: const TextStyle(fontSize: 15))),
                      _buildSettingControl(setting),
                    ],
                  ),
                ),
                if (index < section['settings'].length - 1)
                  Divider(color: Colors.grey.shade200, height: 16),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSettingControl(Map<String, dynamic> setting) {
    final label = setting['label'];

    if (setting['type'] == 'toggle') {
      return Switch(
        value: _toggleStates[label] ?? false,
        onChanged: (bool value) {
          setState(() {
            _toggleStates[label] = value;
          });
        },
        activeColor: Colors.blue,
      );
    } else if (setting['type'] == 'select') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: _selectStates[label],
            items: _dropdownOptions[label]!.map((val) => DropdownMenuItem(value: val, child: Text(val))).toList(),
            onChanged: (String? value) {
              if (value != null) setState(() => _selectStates[label] = value);
            },
            style: const TextStyle(fontSize: 14, color: Colors.black87),
          ),
        ),
      );
    } else {
      // Return a text field hooked up to the right controller
      return SizedBox(
        width: 150,
        height: 40,
        child: TextField(
          controller: _textControllers[label],
          keyboardType: setting['type'] == 'number' ? TextInputType.number : TextInputType.text,
          textAlign: TextAlign.right,
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            filled: true,
            fillColor: Colors.grey.shade50,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade200)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade200)),
          ),
        ),
      );
    }
  }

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

  Widget _buildInputField(String label, TextEditingController controller, {bool isNumber = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            filled: true,
            fillColor: Colors.grey.shade50,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
          ),
        ),
      ],
    );
  }

  Widget _buildDangerAction(String title, String subtitle, String buttonText) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              Text(subtitle, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
            ],
          ),
        ),
        TextButton(
          onPressed: () {},
          style: TextButton.styleFrom(foregroundColor: Colors.red),
          child: Text(buttonText),
        ),
      ],
    );
  }
}