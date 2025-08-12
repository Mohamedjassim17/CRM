import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/contact_model.dart';
import 'auth_provider.dart';

class ContactsProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  List<Contact> contacts = [];

  // Fetch contacts stream for current user
  Stream<List<Contact>> contactsStream(String uid) {
    return _db.collection('users').doc(uid).collection('contacts')
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => Contact.fromMap(doc.id, doc.data()))
        .toList());
  }

  // Add or update a contact
  Future<void> addOrUpdateContact(String uid, Contact contact) async {
    final contactRef = _db.collection('users').doc(uid).collection('contacts').doc(contact.id);
    await contactRef.set(contact.toMap());
  }

  // Delete a contact
  Future<void> deleteContact(String uid, String contactId) async {
    await _db.collection('users').doc(uid).collection('contacts').doc(contactId).delete();
  }
}
