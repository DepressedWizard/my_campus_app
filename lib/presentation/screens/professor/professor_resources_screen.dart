import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';

class ProfessorResourcesScreen extends StatefulWidget {
  const ProfessorResourcesScreen({super.key});

  @override
  State<ProfessorResourcesScreen> createState() => _ProfessorResourcesScreenState();
}

class _ProfessorResourcesScreenState extends State<ProfessorResourcesScreen> {
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
  String? _selectedCourseId;
  bool _isUploading = false;

  // --- THE FILE UPLOAD ENGINE ---
  Future<void> _uploadResource() async {
    if (_selectedCourseId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a course first!'), backgroundColor: Colors.orange),
      );
      return;
    }

    try {
      // 1. Open the device's file picker (Allow PDFs, Word, PPT)
      // Combining this into a single line with "await" removes the red line!
      // 1. Open the device's file picker (Allow PDFs, Word, PPT)
      FilePickerResult? result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'ppt', 'pptx'],
      );

      if (result == null || result.files.single.path == null) return;

      setState(() => _isUploading = true);

      File file = File(result.files.single.path!);
      String fileName = result.files.single.name;

      // 2. Upload to Firebase Storage inside a folder for this specific course
      final storageRef = FirebaseStorage.instance.ref().child('course_materials/$_selectedCourseId/$fileName');
      final uploadTask = await storageRef.putFile(file);
      
      // 3. Get the permanent link
      final downloadUrl = await uploadTask.ref.getDownloadURL();

      // 4. Save to Firestore so students can see it
      await FirebaseFirestore.instance
          .collection('courses')
          .doc(_selectedCourseId)
          .collection('materials')
          .add({
        'name': fileName,
        'url': downloadUrl,
        'type': fileName.split('.').last, // saves 'pdf', 'doc', etc.
        'uploadedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Resource uploaded successfully!'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to upload: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  // --- DELETE RESOURCE ENGINE ---
  Future<void> _deleteResource(String documentId, String fileName) async {
    try {
      // Delete from Firestore database
      await FirebaseFirestore.instance
          .collection('courses')
          .doc(_selectedCourseId)
          .collection('materials')
          .doc(documentId)
          .delete();

      // Delete the actual physical file from Firebase Storage
      final storageRef = FirebaseStorage.instance.ref().child('course_materials/$_selectedCourseId/$fileName');
      await storageRef.delete();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('File deleted.')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error deleting: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: Column(
        children: [
          // --- HEADER ---
          Container(
            padding: const EdgeInsets.only(top: 60, left: 16, right: 24, bottom: 24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.indigo.shade800, Colors.indigo.shade500],
              ),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
            ),
            child: Row(
              children: [
                IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => Navigator.pop(context)),
                const SizedBox(width: 8),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Course Resources', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                    Text('Manage files for your subjects', style: TextStyle(fontSize: 14, color: Colors.white70)),
                  ],
                ),
              ],
            ),
          ),

          // --- COURSE SELECTION & UPLOAD ---
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Select Subject', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
                  const SizedBox(height: 8),
                  
                  // 1. STREAM: Fetch courses assigned strictly to THIS professor
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('courses').where('professorId', isEqualTo: currentUserId).snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const LinearProgressIndicator();
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(8)),
                          child: const Text('No courses have been assigned to you by the Admin yet.', style: TextStyle(color: Colors.red)),
                        );
                      }

                      final courses = snapshot.data!.docs;
                      
                      // Auto-select the first course if none is selected yet
                      if (_selectedCourseId == null && courses.isNotEmpty) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          setState(() => _selectedCourseId = courses.first.id);
                        });
                      }

                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedCourseId,
                            isExpanded: true,
                            hint: const Text('Choose a course...'),
                            items: courses.map((doc) {
                              final data = doc.data() as Map<String, dynamic>;
                              return DropdownMenuItem<String>(
                                value: doc.id,
                                child: Text('${data['code']} - ${data['name']}'),
                              );
                            }).toList(),
                            onChanged: (val) => setState(() => _selectedCourseId = val),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),

                  // Upload Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: (_selectedCourseId == null || _isUploading) ? null : _uploadResource,
                      icon: _isUploading 
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.upload_file),
                      label: Text(_isUploading ? 'Uploading...' : 'Upload File (PDF, PPT, DOC)'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.indigo,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // --- LIST OF UPLOADED MATERIALS ---
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Uploaded Materials', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 8),

          Expanded(
            child: _selectedCourseId == null
                ? const Center(child: Text('Select a course to view materials', style: TextStyle(color: Colors.grey)))
                : StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('courses')
                        .doc(_selectedCourseId)
                        .collection('materials')
                        .orderBy('uploadedAt', descending: true)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                      
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.folder_open, size: 64, color: Colors.grey.shade300),
                              const SizedBox(height: 16),
                              Text('No files uploaded for this course.', style: TextStyle(color: Colors.grey.shade600)),
                            ],
                          ),
                        );
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8),
                        itemCount: snapshot.data!.docs.length,
                        itemBuilder: (context, index) {
                          final doc = snapshot.data!.docs[index];
                          final data = doc.data() as Map<String, dynamic>;
                          
                          String dateString = 'Just now';
                          if (data['uploadedAt'] != null) {
                            dateString = DateFormat('MMM d, h:mm a').format((data['uploadedAt'] as Timestamp).toDate());
                          }

                          // Determine Icon Color based on file type
                          Color iconColor = Colors.grey;
                          IconData iconData = Icons.insert_drive_file;
                          final type = data['type'].toString().toLowerCase();
                          
                          if (type.contains('pdf')) { iconColor = Colors.red; iconData = Icons.picture_as_pdf; }
                          else if (type.contains('doc')) { iconColor = Colors.blue; iconData = Icons.description; }
                          else if (type.contains('ppt')) { iconColor = Colors.orange; iconData = Icons.slideshow; }

                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                              leading: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(color: iconColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                                child: Icon(iconData, color: iconColor),
                              ),
                              title: Text(data['name'] ?? 'File', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                              subtitle: Text('Uploaded: $dateString', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.red),
                                onPressed: () => _deleteResource(doc.id, data['name']),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}