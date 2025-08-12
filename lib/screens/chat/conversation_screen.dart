import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../Provider/chat_provider.dart';
import '../../models/message_model.dart';

class ConversationScreen extends StatefulWidget {
  final String peerId;
  final String chatId;

  const ConversationScreen({
    super.key,
    required this.peerId,
    required this.chatId,
  });

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _sending = false;

  Future<void> _sendText(String text) async {
    if (text.trim().isEmpty) return;
    final senderId = FirebaseAuth.instance.currentUser!.uid;
    final chatProv = Provider.of<ChatProvider>(context, listen: false);
    await chatProv.sendMessage(
      chatId: widget.chatId,
      senderId: senderId,
      text: text.trim(),
    );
    _controller.clear();
    await Future.delayed(const Duration(milliseconds: 100));
    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  Future<void> _sendImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 75);
    if (picked == null) return;

    setState(() => _sending = true);
    final file = File(picked.path);
    final senderId = FirebaseAuth.instance.currentUser!.uid;
    final chatProv = Provider.of<ChatProvider>(context, listen: false);

    try {
      await chatProv.sendImageFile(
        chatId: widget.chatId,
        senderId: senderId,
        imageFile: file,
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Image send failed: $e')),
      );
    } finally {
      setState(() => _sending = false);
    }
  }

  String _formatTimestamp(Timestamp? t) {
    if (t == null) return '';
    final dt = t.toDate();
    final isToday = dt.day == DateTime.now().day &&
        dt.month == DateTime.now().month &&
        dt.year == DateTime.now().year;
    final time = TimeOfDay.fromDateTime(dt).format(context);
    return isToday ? time : '${dt.day}/${dt.month} $time';
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser!.uid;
    final chatProv = Provider.of<ChatProvider>(context, listen: false);

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        title: FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance.collection('users').doc(widget.peerId).get(),
          builder: (context, snap) {
            final doc = snap.data;
            final name = doc?.get('name') ?? 'User';
            final pic = doc?.get('profilePic');
            return Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundImage: (pic != null && pic.isNotEmpty)
                      ? NetworkImage(pic)
                      : null,
                  child: (pic == null || pic.isEmpty)
                      ? const Icon(Icons.person, size: 20)
                      : null,
                ),
                const SizedBox(width: 12),
                Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            );
          },
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<QueryDocumentSnapshot>>(
              stream: chatProv.messagesStream(widget.chatId),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data!;
                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final msgDoc = docs[index];
                    final msg = ChatMessage.fromDoc(msgDoc);
                    final isMe = msg.senderId == currentUid;

                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.75,
                        ),
                        child: Card(
                          color: isMe ? Colors.blue.shade50 : Colors.white,
                          elevation: 1,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(16),
                              topRight: const Radius.circular(16),
                              bottomLeft: isMe
                                  ? const Radius.circular(16)
                                  : const Radius.circular(0),
                              bottomRight: isMe
                                  ? const Radius.circular(0)
                                  : const Radius.circular(16),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (msg.text.isNotEmpty)
                                  Text(
                                    msg.text,
                                    style: const TextStyle(fontSize: 15),
                                  ),
                                if (msg.imageUrl.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.network(msg.imageUrl, width: 220),
                                    ),
                                  ),
                                const SizedBox(height: 4),
                                Text(
                                  _formatTimestamp(msg.timestamp),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          if (_sending) const LinearProgressIndicator(),
          SafeArea(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.photo, color: Colors.blue),
                    onPressed: _sendImage,
                  ),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: TextField(
                        controller: _controller,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          hintText: 'Type a message...',
                          border: InputBorder.none,
                        ),
                        onSubmitted: _sendText,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  CircleAvatar(
                    backgroundColor: Colors.blue,
                    radius: 22,
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white),
                      onPressed: () => _sendText(_controller.text),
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
