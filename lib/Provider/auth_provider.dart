import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';


import '../image_picker.dart';

class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  

  User? get user => _auth.currentUser;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  /// Signup with email, password, name, optional profile image

  Future<String?> signUp({
    required String name,
    required String email,
    required String password,
    File? profileImage,
  }) async {
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final uid = userCredential.user!.uid;
      String? photoUrl;

      if (profileImage != null && await profileImage.exists()) {
        photoUrl = await ImageUploader.uploadImage(profileImage);
        if (photoUrl != null) {
          // Update Auth user profile photo URL
          await userCredential.user!.updatePhotoURL(photoUrl);
        }
      }

      // Save user info in Firestore
      await _firestore.collection('users').doc(uid).set({
        'name': name,
        'email': email,
        'profilePic': photoUrl ?? '',
        'createdAt': FieldValue.serverTimestamp(),
      });

      notifyListeners();
      return null; // success

    } catch (e) {
      return e.toString();
    }
  }


  /// Login with email & password
  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      notifyListeners();
      return null; // success
    } on FirebaseAuthException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  /// Logout
  Future<void> signOut() async {
    await _auth.signOut();
    notifyListeners();
  }
}
