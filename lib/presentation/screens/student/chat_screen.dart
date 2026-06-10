import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// --- MAIN CHAT LIST SCREEN (Contacts / Directory) ---
class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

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
                  'Directory',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ],
            ),
          ),

          // Main Content Area
          Expanded(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Search users...',
                      prefixIcon: const Icon(Icons.search, color: Colors.grey),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                
                // LIVE USER LIST FROM FIREBASE
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('users').snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return const Center(child: Text('No users found.'));
                      }

                      // Filter out the currently logged-in user so you don't chat with yourself
                      final users = snapshot.data!.docs.where((doc) => doc.id != currentUserId).toList();

                      return ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0),
                        itemCount: users.length,
                        itemBuilder: (context, index) {
                          final userData = users[index].data() as Map<String, dynamic>;
                          final userId = users[index].id;
                          
                          // Fallbacks if data is missing
                          final email = userData['email'] ?? 'Unknown User';
                          final name = email.split('@')[0]; // Quick way to get a name from an email
                          final role = (userData['role'] ?? 'student').toString().toUpperCase();
                          final avatar = role == 'PROFESSOR' ? '👨‍🏫' : (role == 'ADMIN' ? '🛡️' : '👨‍🎓');

                          return GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => ChatDetailScreen(
                                    receiverId: userId,
                                    receiverName: name,
                                    receiverRole: role,
                                    avatar: avatar,
                                  ),
                                ),
                              );
                            },
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2)),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Text(avatar, style: const TextStyle(fontSize: 32)),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                        const SizedBox(height: 4),
                                        Text(role, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                                      ],
                                    ),
                                  ),
                                ],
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
          ),
        ],
      ),
    );
  }
}


// --- ACTIVE CHAT MESSAGE SCREEN ---
class ChatDetailScreen extends StatefulWidget {
  final String receiverId;
  final String receiverName;
  final String receiverRole;
  final String avatar;

  const ChatDetailScreen({
    super.key, 
    required this.receiverId,
    required this.receiverName,
    required this.receiverRole,
    required this.avatar,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;

  // THE LIVE SENDING ENGINE
  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    _messageController.clear(); // Clear UI instantly

    try {
      await FirebaseFirestore.instance.collection('chats').add({
        'senderId': currentUserId,
        'receiverId': widget.receiverId,
        'message': text,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: Column(
        children: [
          // --- Header ---
          Container(
            padding: const EdgeInsets.only(top: 60, left: 16, right: 24, bottom: 16),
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
                Text(widget.avatar, style: const TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.receiverName,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      Text(
                        widget.receiverRole,
                        style: const TextStyle(fontSize: 13, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // --- THE LIVE MESSAGES FEED ---
         // --- THE SECURE LIVE MESSAGES FEED ---
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              // 1. Secure Query: We only ask for messages belonging to these two users.
              // Because we removed .orderBy() from here, Firebase DOES NOT need an index!
              stream: FirebaseFirestore.instance
                  .collection('chats')
                  .where(Filter.or(
                    Filter.and(Filter("senderId", isEqualTo: currentUserId), Filter("receiverId", isEqualTo: widget.receiverId)),
                    Filter.and(Filter("senderId", isEqualTo: widget.receiverId), Filter("receiverId", isEqualTo: currentUserId)),
                  ))
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      // I made this Selectable so if there is ever another error, you can copy it!
                      child: SelectableText('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)),
                    ),
                  );
                }
                
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No messages yet. Say hi!', style: TextStyle(color: Colors.grey)));
                }

                // 2. The Final Fix: Sort the times locally in Dart!
                final allMessages = snapshot.data!.docs.map((doc) => doc.data() as Map<String, dynamic>).toList();
                
                allMessages.sort((a, b) {
                  final timeA = a['timestamp'] as Timestamp?;
                  final timeB = b['timestamp'] as Timestamp?;
                  if (timeA == null) return -1; // Keeps new "Sending..." messages at the top
                  if (timeB == null) return 1;
                  return timeB.compareTo(timeA); // Sorts newest to oldest
                });

                return ListView.builder(
                  reverse: true, // Flips list to act like WhatsApp
                  padding: const EdgeInsets.all(24.0),
                  itemCount: allMessages.length,
                  itemBuilder: (context, index) {
                    final msg = allMessages[index];
                    bool isMe = msg['senderId'] == currentUserId;
                    
                    String timeString = 'Sending...';
                    if (msg['timestamp'] != null) {
                      final date = (msg['timestamp'] as Timestamp).toDate();
                      timeString = '${date.hour}:${date.minute.toString().padLeft(2, '0')}';
                    }

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16.0),
                      child: Row(
                        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
                        children: [
                          Container(
                            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: isMe ? Colors.blue : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: isMe ? null : Border.all(color: Colors.grey.shade300),
                            ),
                            child: Column(
                              crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                              children: [
                                Text(
                                  msg['message'] ?? '...',
                                  style: TextStyle(color: isMe ? Colors.white : Colors.black87, fontSize: 15),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  timeString,
                                  style: TextStyle(color: isMe ? Colors.white70 : Colors.grey.shade500, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // --- THE MESSAGE INPUT FIELD ---
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    decoration: const BoxDecoration(color: Colors.blue, shape: BoxShape.circle),
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white),
                      onPressed: _sendMessage,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}