import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../image_picker.dart'; // your ImgBB helper

class ChatProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Create a deterministic chatId for two users (order-independent)
  String chatIdFor(String a, String b) {
    final ordered = [a, b]..sort();
    return '${ordered[0]}_${ordered[1]}';
  }

  /// Send a message (text or imageUrl)
  Future<void> sendMessage({
    required String chatId,
    required String senderId,
    String? text,
    String? imageUrl,
  }) async {
    final messagesRef = _db.collection('chats').doc(chatId).collection('messages');
    final data = {
      'senderId': senderId,
      'text': text ?? '',
      'imageUrl': imageUrl ?? '',
      'timestamp': FieldValue.serverTimestamp(),
    };
    await messagesRef.add(data);

    // update chat meta
    await _db.collection('chats').doc(chatId).set({
      'participants': chatId.split('_'),
      'lastMessage': text != null && text.isNotEmpty ? text : (imageUrl != null ? 'Image' : ''),
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Upload an image (ImgBB) and send as a message
  Future<void> sendImageFile({
    required String chatId,
    required String senderId,
    required File imageFile,
  }) async {
    final imageUrl = await ImageUploader.uploadImage(imageFile);
    if (imageUrl != null) {
      await sendMessage(chatId: chatId, senderId: senderId, imageUrl: imageUrl);
    } else {
      throw Exception('Image upload failed');
    }
  }

  /// Stream messages for a chatId
  Stream<List<QueryDocumentSnapshot>> messagesStream(String chatId) {
    return _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snap) => snap.docs);
  }
  Stream<QuerySnapshot> chatsForUser(String uid) {
    return _db
        .collection('chats')
        .where('participants', arrayContains: uid)
        .orderBy('lastUpdated', descending: true)
        .snapshots();
  }
}
