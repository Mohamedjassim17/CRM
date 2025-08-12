// lib/screens/chat_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../Provider/chat_provider.dart';
import 'conversation_screen.dart';
import 'package:provider/provider.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  String _formatTime(Timestamp? t, BuildContext context) {
    if (t == null) return '';
    final dt = t.toDate();
    final now = DateTime.now();
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      return TimeOfDay.fromDateTime(dt).format(context); // "10:34 AM"
    }
    if (dt.isAfter(now.subtract(const Duration(days: 7)))) {
      // show weekday for last week
      return ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'][dt.weekday - 1];
    }
    return '${dt.day}/${dt.month}/${dt.year % 100}';
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser!.uid;
    final chatProv = Provider.of<ChatProvider>(context, listen: false);
    final db = FirebaseFirestore.instance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages',style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),),
        backgroundColor: Colors.blue,
        centerTitle: true,
        elevation: 1,
        actions: [

        ],
      ),
      backgroundColor: Colors.grey.shade100,
      body: Column(
        children: [
          // Optional header / quick actions
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const Icon(Icons.people, color: Color(0xFF1565C0)),
                const SizedBox(width: 10),
                const Expanded(child: Text('All users', style: TextStyle(fontWeight: FontWeight.w600))),
                // You can add a "New group" or "New chat" button here
              ],
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              // stream all users; we will show all registered users (except current)
              stream: db.collection('users').snapshots(),
              builder: (context, usersSnap) {
                if (usersSnap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final usersDocs = usersSnap.data?.docs.where((d) => d.id != currentUid).toList() ?? [];

                if (usersDocs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.person_off, size: 80, color: Colors.grey[400]),
                        const SizedBox(height: 12),
                        const Text('No other users found', style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: usersDocs.length,
                  separatorBuilder: (_, __) => const Divider(height: 1, indent: 80),
                  itemBuilder: (context, index) {
                    final userDoc = usersDocs[index];
                    final uid = userDoc.id;
                    final name = userDoc.get('name') ?? 'User';
                    final profilePic = (userDoc.data() as Map<String, dynamic>)['profilePic'] ?? '';

                    // Build chatId (use provider helper)
                    final chatId = chatProv.chatIdFor(currentUid, uid);

                    // Get last message preview by reading chat doc
                    final chatDocRef = db.collection('chats').doc(chatId);

                    return StreamBuilder<DocumentSnapshot>(
                      stream: chatDocRef.snapshots(),
                      builder: (context, chatSnap) {
                        String lastMessage = '';
                        Timestamp? lastUpdated;
                        if (chatSnap.hasData && chatSnap.data!.exists) {
                          final data = chatSnap.data!.data() as Map<String, dynamic>;
                          lastMessage = data['lastMessage'] ?? '';
                          lastUpdated = data['lastUpdated'];
                        }

                        return ListTile(
                          onTap: () async {
                            // ensure chat doc exists
                            await chatDocRef.set({
                              'participants': [currentUid, uid],
                              'lastMessage': lastMessage,
                              'lastUpdated': FieldValue.serverTimestamp(),
                            }, SetOptions(merge: true));

                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ConversationScreen(peerId: uid, chatId: chatId),
                              ),
                            );
                          },
                          contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                          leading: CircleAvatar(
                            radius: 28,
                            backgroundColor: Colors.blue.shade50,
                            backgroundImage: (profilePic != null && profilePic.isNotEmpty) ? NetworkImage(profilePic) : null,
                            child: (profilePic == null || profilePic.isEmpty) ? Text(name.isNotEmpty ? name[0] : 'U') : null,
                          ),
                          title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(
                            lastMessage.isNotEmpty ? lastMessage : 'Tap to start conversation',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                          trailing: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _formatTime(lastUpdated, context),
                                style: TextStyle(color: Colors.grey[500], fontSize: 12),
                              ),
                              const SizedBox(height: 6),

                            ],
                          ),
                        );
                      },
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
