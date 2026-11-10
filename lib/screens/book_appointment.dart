import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/teacher_model.dart';
import '../providers/auth_provider.dart';
import '../providers/appointment_provider.dart';

class BookAppointment extends StatefulWidget {
  final TeacherModel teacher;
  const BookAppointment({
    super.key,
    required this.teacher,
  });

  @override
  State<BookAppointment> createState() =>
      _BookAppointmentState();
}
class _BookAppointmentState
    extends State<BookAppointment> {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;
  DateTime? selectedDate;
  TimeOfDay? selectedTime;
  bool isLoadingAvailability = false;
  bool isCheckingTime = false;
  bool isBooking = false;
  List<Map<String, String>> availability = [];
  String getDayName(DateTime date) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return days[date.weekday - 1];
  }
  Future<void> selectDate() async {
    final DateTime? picked =
        await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(
        const Duration(days: 365),
      ),
    );
    if (picked == null) {
      return;
    }
    setState(() {
      selectedDate = picked;
      selectedTime = null;
      availability = [];
      isLoadingAvailability = true;
    });
    await loadAvailability(picked);
    if (!mounted) return;
    setState(() {
      isLoadingAvailability = false;
    });
  }
  Future<void> loadAvailability(
    DateTime date,
  ) async {
    try {
      final dayName = getDayName(date);
      final snapshot = await _firestore
          .collection('teachers')
          .doc(widget.teacher.id)
          .collection('availability')
          .where(
            'day',
            isEqualTo: dayName,
          )
          .get();
      final List<Map<String, String>> loaded =
          [];
      for (final doc in snapshot.docs) {
        final data = doc.data();
        loaded.add({
          'startTime':
              data['startTime'] ?? '',
          'endTime':
              data['endTime'] ?? '',
        });
      }
      if (!mounted) return;
      setState(() {
        availability = loaded;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        availability = [];
      });
    }
  }
  Future<bool> isTimeAlreadyBooked(
    DateTime date,
    TimeOfDay time,
  ) async {
    final String dateString =
        '${date.day}/'
        '${date.month}/'
        '${date.year}';
    final String timeString =
        time.format(context);
    final snapshot = await _firestore
        .collection('appointments')
        .where(
          'teacherId',
          isEqualTo: widget.teacher.id,
        )
        .where(
          'date',
          isEqualTo: dateString,
        )
        .where(
          'time',
          isEqualTo: timeString,
        )
        .limit(1)
        .get();
    return snapshot.docs.isNotEmpty;
  }
  Future<void> selectTime() async {
    if (selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please select a date first.',
          ),
        ),
      );
      return;
    }
    final TimeOfDay? picked =
        await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked == null) {
      return;
    }
    setState(() {
      isCheckingTime = true;
    });
    try {
      final alreadyBooked =
          await isTimeAlreadyBooked(
        selectedDate!,
        picked,
      );
      if (!mounted) return;
      if (alreadyBooked) {
        setState(() {
          selectedTime = null;
          isCheckingTime = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'This time is already booked. '
              'Please choose another time.',
            ),
          ),
        );
        return;
      }
      setState(() {
        selectedTime = picked;
        isCheckingTime = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isCheckingTime = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not check this time.',
          ),
        ),
      );
    }
  }
  Future<void> bookAppointment() async {
  if (selectedDate == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Please select a date.',
        ),
      ),
    );
    return;
  }
  if (selectedTime == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Please select a time.',
        ),
      ),
    );
    return;
  }
  final auth = Provider.of<AuthProvider>(
    context,
    listen: false,
  );
  final appointmentProvider =
      Provider.of<AppointmentProvider>(
    context,
    listen: false,
  );
  final user = auth.currentUser;
  if (user == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Please login first.',
        ),
      ),
    );
    return;
  }
  final String date =
      '${selectedDate!.day}/'
      '${selectedDate!.month}/'
      '${selectedDate!.year}';
  final String time =
      selectedTime!.format(context);
  final String studentName =
      user.displayName ?? 'Student';
  final bool? confirmed =
      await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text(
          'Confirm Appointment?',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Text(
              'Teacher: ${widget.teacher.name}',
            ),
            const SizedBox(height: 8),
            Text(
              'Department: '
              '${widget.teacher.department}',
            ),
            const SizedBox(height: 8),
            Text(
              'Date: $date',
            ),
            const SizedBox(height: 8),
            Text(
              'Time: $time',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(
                dialogContext,
                false,
              );
            },
            child: const Text(
              'Cancel',
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(
                dialogContext,
                true,
              );
            },
            child: const Text(
              'Confirm',
            ),
          ),
        ],
      );
    },
  );
  if (confirmed != true) {
    return;
  }
  setState(() {
    isBooking = true;
  });
  final success =
      await appointmentProvider.bookAppointment(
    studentId: user.uid,
    teacherId: widget.teacher.id,
    teacherName: widget.teacher.name,
    studentName: studentName,
    date: date,
    time: time,
  );
  if (!mounted) return;
  setState(() {
    isBooking = false;
  });
  if (success) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Appointment booked successfully!',
        ),
      ),
    );
    Navigator.pop(context);
  } else {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          appointmentProvider.errorMessage ??
              'Could not book appointment.',
        ),
      ),
    );
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Book Appointment',
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                widget.teacher.name,
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight:
                      FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.teacher.department,
                style: const TextStyle(
                  fontSize: 17,
                ),
              ),
              Text(
                widget.teacher.position,
                style: const TextStyle(
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: OutlinedButton.icon(
                  icon: const Icon(
                    Icons.calendar_today,
                  ),
                  label: Text(
                    selectedDate == null
                        ? 'Select Date'
                        : '${selectedDate!.day}/'
                          '${selectedDate!.month}/'
                          '${selectedDate!.year}',
                  ),
                  onPressed: selectDate,
                ),
              ),
              const SizedBox(height: 16),
              if (selectedDate != null)
                Text(
                  'Day: ${getDayName(selectedDate!)}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
              const SizedBox(height: 16),
              if (isLoadingAvailability)
                const Center(
                  child:
                      CircularProgressIndicator(),
                )
              else if (availability.isNotEmpty) ...[
                const Text(
                  'Teacher Availability:',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                ...availability.map(
                  (slot) {
                    return Padding(
                      padding:
                          const EdgeInsets.only(
                        bottom: 6,
                      ),
                      child: Text(
                        '${slot['startTime']} - '
                        '${slot['endTime']}',
                        style:
                            const TextStyle(
                          fontSize: 16,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                const Text(
                  'You can select your preferred '
                  'time below.',
                  style: TextStyle(
                    color: Colors.grey,
                  ),
                ),
              ] else if (selectedDate != null) ...[
                const Text(
                  'No specific availability has '
                  'been set for this day.',
                  style: TextStyle(
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'You can select your preferred '
                  'time below.',
                  style: TextStyle(
                    color: Colors.grey,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: OutlinedButton.icon(
                  icon: const Icon(
                    Icons.access_time,
                  ),
                  label: isCheckingTime
                      ? const Text(
                          'Checking time...',
                        )
                      : Text(
                          selectedTime == null
                              ? 'Select Your Time'
                              : selectedTime!
                                  .format(
                                  context,
                                ),
                        ),
                  onPressed:
                      isCheckingTime
                          ? null
                          : selectTime,
                ),
              ),
              const SizedBox(height: 12),
              if (selectedTime != null)
                Text(
                  'Selected Time: '
                  '${selectedTime!.format(context)}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed:
                      isBooking
                          ? null
                          : bookAppointment,
                  child: isBooking
                      ? const CircularProgressIndicator()
                      : const Text(
                          'Confirm Appointment',
                          style: TextStyle(
                            fontSize: 17,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
