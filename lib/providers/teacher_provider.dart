import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/teacher_model.dart';

class TeacherProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;
  List<TeacherModel> _teachers = [];
  String _searchQuery = '';
  bool _isLoading = false;
  String? _errorMessage;
  List<TeacherModel> get teachers {
    if (_searchQuery.isEmpty) {
      return _teachers;
    }
    final query = _searchQuery.toLowerCase();
    return _teachers.where((teacher) {
      return teacher.name.toLowerCase().contains(query) ||
          teacher.department.toLowerCase().contains(query) ||
          teacher.position.toLowerCase().contains(query);
    }).toList();
  }
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Future<void> loadTeachers() async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
      final snapshot = await _firestore
          .collection('teachers')
          .get();
      _teachers = snapshot.docs.map((doc) {
        final data = doc.data();
        return TeacherModel(
          id: doc.id,
          name: data['name'] ?? '',
          department: data['department'] ?? '',
          position: data['position'] ?? '',
          email: data['email'] ?? '',
        );
      }).toList();
      _isLoading = false;
      notifyListeners();
    } on FirebaseException catch (e) {
      _isLoading = false;
      _errorMessage =
          e.message ?? 'Could not load teachers.';
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Could not load teachers.';
      notifyListeners();
    }
  }
  void searchTeacher(String query) {
    _searchQuery = query;
    notifyListeners();
  }
}
