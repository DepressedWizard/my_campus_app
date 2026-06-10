import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
  
  String? selectedChatId;
  String? selectedChatName;
  String? selectedChatAvatar;
  
  final TextEditingController _messageController = TextEditingController();
  String searchQuery = '';

  // --- SEND MESSAGE FUNCTION ---
  Future<void> _handleSendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || selectedChatId == null) return;

    _messageController.clear(); // Clear UI instantly for better feel

    try {
      // 1. Add the new message to the subcollection
      await FirebaseFirestore.instance
          .collection('chats')
          .doc(selectedChatId)
          .collection('messages')
          .add({
        'text': text,
        'senderId': currentUserId,
        'timestamp': FieldValue.serverTimestamp(),
      });

      // 2. Update the parent chat document with the last message
      await FirebaseFirestore.instance.collection('chats').doc(selectedChatId).update({
        'lastMessage': text,
        'lastMessageTime': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error sending: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (selectedChatId != null) {
      return _buildActiveChat();
    }
    return _buildInbox();
  }

  // --- VIEW 1: THE LIVE INBOX ---
  Widget _buildInbox() {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      // Optional: Add a FAB to start new chats
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.blue.shade700,
        child: const Icon(Icons.message, color: Colors.white),
        onPressed: () {
          // TODO: Open a bottom sheet showing a roster to pick a student to message
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Start new chat coming soon!')));
        },
      ),
      body: Column(
        children: [
          // Inbox Header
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
                const Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(top: 8.0),
                    child: Text(
                      'Messages',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Inbox Content
          Expanded(
            child: Column(
              children: [
                // Search Bar
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: TextField(
                    onChanged: (val) => setState(() => searchQuery = val.toLowerCase()),
                    decoration: InputDecoration(
                      hintText: 'Search conversations...',
                      prefixIcon: const Icon(Icons.search, color: Colors.grey),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 16),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade200)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade200)),
                    ),
                  ),
                ),

                // --- LIVE CONVERSATION LIST ---
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    // Fetch chats where this user is a participant
                    stream: FirebaseFirestore.instance
                        .collection('chats')
                        .where('participants', arrayContains: currentUserId)
                        .orderBy('lastMessageTime', descending: true)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return const Center(child: Text('No messages yet.', style: TextStyle(color: Colors.grey)));
                      }

                      final conversations = snapshot.data!.docs;

                      return ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        itemCount: conversations.length,
                        itemBuilder: (context, index) {
                          final conv = conversations[index].data() as Map<String, dynamic>;
                          final chatId = conversations[index].id;
                          
                          // Determine the OTHER person's details
                          List participants = conv['participants'] ?? [];
                          List participantNames = conv['participantNames'] ?? ['Unknown', 'Unknown'];
                          
                          int myIndex = participants.indexOf(currentUserId);
                          int otherIndex = myIndex == 0 ? 1 : 0;
                          
                          String displayTitle = participantNames.length > otherIndex ? participantNames[otherIndex] : 'Unknown';
                          String avatar = conv['isGroup'] == true ? '👥' : '👨‍🎓'; // Default to student emoji

                          // Format time safely
                          String timeStr = '';
                          if (conv['lastMessageTime'] != null) {
                            DateTime dt = (conv['lastMessageTime'] as Timestamp).toDate();
                            timeStr = '${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
                          }

                          // Search Filter
                          if (searchQuery.isNotEmpty && !displayTitle.toLowerCase().contains(searchQuery)) {
                            return const SizedBox.shrink();
                          }

                          return GestureDetector(
                            onTap: () => setState(() {
                              selectedChatId = chatId;
                              selectedChatName = displayTitle;
                              selectedChatAvatar = avatar;
                            }),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
                              ),
                              child: Row(
                                children: [
                                  Text(avatar, style: const TextStyle(fontSize: 32)),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(displayTitle, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                            Text(timeStr, style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          conv['lastMessage'] ?? 'Started a conversation',
                                          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    }
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- VIEW 2: THE LIVE ACTIVE CHAT ---
  Widget _buildActiveChat() {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: Column(
        children: [
          // Active Chat Header
          Container(
            padding: const EdgeInsets.only(top: 60, left: 16, right: 24, bottom: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.black87),
                  onPressed: () => setState(() => selectedChatId = null),
                ),
                const SizedBox(width: 8),
                Text(selectedChatAvatar ?? '👤', style: const TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(selectedChatName ?? 'User', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      Text('Student', style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
                    ],
                  ),
                ),
                IconButton(icon: const Icon(Icons.more_vert, color: Colors.grey), onPressed: () {}),
              ],
            ),
          ),

          // --- LIVE MESSAGES LIST ---
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('chats')
                  .doc(selectedChatId)
                  .collection('messages')
                  .orderBy('timestamp', descending: true) // Newest at the bottom
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('Send a message to start the chat!', style: TextStyle(color: Colors.grey)));
                }

                final messages = snapshot.data!.docs;

                return ListView.builder(
                  reverse: true, // Auto-scrolls to the bottom!
                  padding: const EdgeInsets.all(24),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index].data() as Map<String, dynamic>;
                    final isMe = msg['senderId'] == currentUserId;

                    // Format Time
                    String timeStr = '';
                    if (msg['timestamp'] != null) {
                      DateTime dt = (msg['timestamp'] as Timestamp).toDate();
                      timeStr = '${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
                    }

                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: isMe ? Colors.blue.shade600 : Colors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(20),
                            topRight: const Radius.circular(20),
                            bottomLeft: isMe ? const Radius.circular(20) : const Radius.circular(4),
                            bottomRight: isMe ? const Radius.circular(4) : const Radius.circular(20),
                          ),
                          border: isMe ? null : Border.all(color: Colors.grey.shade200),
                          boxShadow: isMe ? [BoxShadow(color: Colors.blue.withOpacity(0.2), blurRadius: 8, offset: const Offset(0, 4))] : [],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              msg['text'] ?? '',
                              style: TextStyle(color: isMe ? Colors.white : Colors.black87, fontSize: 14),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              timeStr,
                              style: TextStyle(color: isMe ? Colors.white70 : Colors.grey.shade500, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              }
            ),
          ),

          // --- BOTTOM INPUT AREA ---
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                IconButton(icon: const Icon(Icons.attach_file, color: Colors.grey), onPressed: () {}),
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Type a message...',
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                    ),
                    onSubmitted: (_) => _handleSendMessage(),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  decoration: const BoxDecoration(color: Colors.blue, shape: BoxShape.circle),
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white, size: 20),
                    onPressed: _handleSendMessage,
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