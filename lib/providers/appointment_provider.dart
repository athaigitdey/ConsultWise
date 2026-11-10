import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/appoinment_model.dart';

class AppointmentProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;
  List<AppointmentModel> _appointments = [];
  bool _isLoading = false;
  String? _errorMessage;
  List<AppointmentModel> get appointments =>
      _appointments;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Future<bool> bookAppointment({
    required String studentId,
    required String teacherId,
    required String teacherName,
    required String studentName,
    required String date,
    required String time,
  }) async {
    try {
      _errorMessage = null;
      final existingAppointment =
          await _firestore
              .collection('appointments')
              .where(
                'teacherId',
                isEqualTo: teacherId,
              )
              .where(
                'date',
                isEqualTo: date,
              )
              .where(
                'time',
                isEqualTo: time,
              )
              .limit(1)
              .get();
      if (existingAppointment.docs.isNotEmpty) {
        _errorMessage =
            'This time slot is already booked. '
            'Please choose another time.';
        notifyListeners();
        return false;
      }
      final docRef =
          await _firestore
              .collection('appointments')
              .add({
        'studentId': studentId,
        'teacherId': teacherId,
        'teacherName': teacherName,
        'studentName': studentName,
        'date': date,
        'time': time,
        'status': 'Pending',
        'notificationStatus': 'pending',
        'statusNotificationStatus': 'pending',
        'createdAt':
            FieldValue.serverTimestamp(),
      });
      final appointment =
          AppointmentModel(
        id: docRef.id,
        studentId: studentId,
        teacherId: teacherId,
        teacherName: teacherName,
        studentName: studentName,
        date: date,
        time: time,
        status: 'Pending',
        createdAt: DateTime.now(),
      );
      _appointments.add(appointment);
      _sortAppointments();
      notifyListeners();
      return true;
    } on FirebaseException catch (e) {
      _errorMessage =
          e.message ??
              'Could not book appointment.';
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage =
          'Could not book appointment.';
      notifyListeners();
      return false;
    }
  }
  Future<void> loadStudentAppointments(
    String studentId,
  ) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
      final snapshot =
          await _firestore
              .collection('appointments')
              .where(
                'studentId',
                isEqualTo: studentId,
              )
              .get();
      _appointments =
          snapshot.docs.map((doc) {
        final data = doc.data();
        DateTime? createdAt;
        final timestamp =
            data['createdAt'];
        if (timestamp is Timestamp) {
          createdAt =
              timestamp.toDate();
        }
        return AppointmentModel(
          id: doc.id,
          studentId:
              data['studentId'] ?? '',
          teacherId:
              data['teacherId'] ?? '',
          teacherName:
              data['teacherName'] ?? '',
          studentName:
              data['studentName'] ?? '',
          date:
              data['date'] ?? '',
          time:
              data['time'] ?? '',
          status:
              data['status'] ?? 'Pending',
          createdAt: createdAt,
        );
      }).toList();
      _sortAppointments();
      _isLoading = false;
      notifyListeners();
    } on FirebaseException catch (e) {
      _isLoading = false;
      _errorMessage =
          e.message ??
              'Could not load appointments.';
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage =
          'Could not load appointments.';
      notifyListeners();
    }
  }
  void _sortAppointments() {
    _appointments.sort((a, b) {
      if (a.createdAt == null &&
          b.createdAt == null) {
        return 0;
      }
      if (a.createdAt == null) {
        return 1;
      }
      if (b.createdAt == null) {
        return -1;
      }
      return b.createdAt!
          .compareTo(a.createdAt!);
    });
  }
}
