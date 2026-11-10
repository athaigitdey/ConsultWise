import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;
  User? _currentUser;
  String? _errorMessage;
  String? _userRole;
  AuthProvider() {
    _currentUser = _auth.currentUser;
  }
  User? get currentUser => _currentUser;
  String? get errorMessage => _errorMessage;
  String? get userRole => _userRole;
  bool get isLoggedIn => _currentUser != null;
  Future<void> saveFcmToken() async {
  try {
    if (_currentUser == null) return;
    final token = await FirebaseMessaging.instance.getToken();
    if (token == null || token.isEmpty) {
      debugPrint('FCM token was not received.');
      return;
    }
    await _firestore
        .collection('users')
        .doc(_currentUser!.uid)
        .set(
      {'fcmToken': token},
      SetOptions(merge: true),
    );
    debugPrint('FCM token saved successfully.');
  } catch (e) {
    debugPrint('Error saving FCM token: $e');
  }
}
  Future<bool> register(
    String name,
    String email,
    String password,
    String role, {
    String roll = '',
    String series = '',
    String department = '',
  }) async {
    try {
      _errorMessage = null;
      final UserCredential result =
          await _auth
              .createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      _currentUser = result.user;
      if (_currentUser == null) {
        _errorMessage =
            'Could not create account.';
        notifyListeners();
        return false;
      }
      await _currentUser!.updateDisplayName(
        name.trim(),
      );
      await _firestore
          .collection('users')
          .doc(_currentUser!.uid)
          .set({
        'name': name.trim(),
        'email': email.trim(),
        'role': role,
        'roll': roll.trim(),
        'series': series.trim(),
        'department': department.trim(),
        'createdAt':
            FieldValue.serverTimestamp(),
      });
      _userRole = role;
      await saveFcmToken();
      await _currentUser!.reload();
      _currentUser =
          _auth.currentUser;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage =
          _getAuthErrorMessage(e);
      notifyListeners();
      return false;
    } on FirebaseException catch (e) {
      _errorMessage =
          'Database error: '
          '${e.message ?? 'Please try again.'}';
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage =
          'Something went wrong.';
      notifyListeners();
      return false;
    }
  }
  Future<bool> login(
    String email,
    String password,
  ) async {
    try {
      _errorMessage = null;
      final UserCredential result =
          await _auth
              .signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      _currentUser = result.user;
      if (_currentUser == null) {
        _errorMessage = 'Login failed.';
        notifyListeners();
        return false;
      }
      final userDocument =
          await _firestore
              .collection('users')
              .doc(_currentUser!.uid)
              .get();
      if (userDocument.exists) {
        final data =
            userDocument.data();
        _userRole = data?['role'];
      }
      await saveFcmToken();
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage =
          _getAuthErrorMessage(e);
      notifyListeners();
      return false;
    } on FirebaseException catch (e) {
      _errorMessage =
          'Database error: '
          '${e.message ?? 'Please try again.'}';
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage =
          'Something went wrong.';
      notifyListeners();
      return false;
    }
  }
  Future<Map<String, dynamic>?>
      getStudentInfo(
    String studentId,
  ) async {
    try {
      final document =
          await _firestore
              .collection('users')
              .doc(studentId)
              .get();
      if (!document.exists) {
        return null;
      }
      return document.data();
    } catch (e) {
      return null;
    }
  }
  Future<void> logout() async {
    await _auth.signOut();
    _currentUser = null;
    _userRole = null;
    notifyListeners();
  }
  String _getAuthErrorMessage(
    FirebaseAuthException e,
  ) {
    switch (e.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'network-request-failed':
        return 'Please check your internet connection.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      default:
        return e.message ??
            'Authentication failed.';
    }
  }
}

