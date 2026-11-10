import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class TeacherAvailability extends StatefulWidget {
  const TeacherAvailability({super.key});

  @override
  State<TeacherAvailability> createState() =>
      _TeacherAvailabilityState();
}
class _TeacherAvailabilityState
    extends State<TeacherAvailability> {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;
  final List<String> days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  String selectedDay = 'Monday';
  TimeOfDay? startTime;
  TimeOfDay? endTime;
  bool isLoading = false;
  Future<void> selectStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        startTime = picked;
      });
    }
  }
  Future<void> selectEndTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        endTime = picked;
      });
    }
  }
  Future<String?> findTeacherId() async {
    final auth = Provider.of<AuthProvider>(
      context,
      listen: false,
    );
    final user = auth.currentUser;
    if (user == null || user.email == null) {
      return null;
    }
    final snapshot = await _firestore
        .collection('teachers')
        .where(
          'email',
          isEqualTo: user.email,
        )
        .limit(1)
        .get();
    if (snapshot.docs.isEmpty) {
      return null;
    }
    return snapshot.docs.first.id;
  }
  Future<void> saveAvailability() async {
    if (startTime == null || endTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please select start and end time.',
          ),
        ),
      );
      return;
    }
    setState(() {
      isLoading = true;
    });
    try {
      final teacherId = await findTeacherId();
      if (teacherId == null) {
        throw Exception(
          'Teacher profile not found.',
        );
      }
      final start =
          startTime!.format(context);
      final end =
          endTime!.format(context);
      await _firestore
          .collection('teachers')
          .doc(teacherId)
          .collection('availability')
          .add({
        'day': selectedDay,
        'startTime': start,
        'endTime': end,
        'createdAt':
            FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      setState(() {
        startTime = null;
        endTime = null;
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Availability added successfully.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not save availability: $e',
          ),
        ),
      );
    }
  }
  Future<void> deleteAvailability(
    String teacherId,
    String availabilityId,
  ) async {
    try {
      await _firestore
          .collection('teachers')
          .doc(teacherId)
          .collection('availability')
          .doc(availabilityId)
          .delete();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Availability deleted.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not delete availability.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(
      context,
      listen: false,
    );
    final user = auth.currentUser;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Teacher Availability',
        ),
      ),
      body: user == null
          ? const Center(
              child: Text(
                'Please login first.',
              ),
            )
          : FutureBuilder<String?>(
              future: findTeacherId(),
              builder: (
                context,
                snapshot,
              ) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child:
                        CircularProgressIndicator(),
                  );
                }
                final teacherId =
                    snapshot.data;
                if (teacherId == null) {
                  return const Center(
                    child: Text(
                      'Teacher profile not found.',
                    ),
                  );
                }
                return Padding(
                  padding:
                      const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Add Available Time',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 20),
                      DropdownButtonFormField<String>(
                        initialValue:
                            selectedDay,
                        decoration:
                            const InputDecoration(
                          labelText: 'Day',
                          border:
                              OutlineInputBorder(),
                        ),
                        items: days.map((day) {
                          return DropdownMenuItem(
                            value: day,
                            child: Text(day),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              selectedDay = value;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child:
                            OutlinedButton.icon(
                          icon: const Icon(
                            Icons.access_time,
                          ),
                          label: Text(
                            startTime == null
                                ? 'Select Start Time'
                                : startTime!
                                    .format(
                                    context,
                                  ),
                          ),
                          onPressed:
                              selectStartTime,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child:
                            OutlinedButton.icon(
                          icon: const Icon(
                            Icons.access_time,
                          ),
                          label: Text(
                            endTime == null
                                ? 'Select End Time'
                                : endTime!.format(
                                    context,
                                  ),
                          ),
                          onPressed:
                              selectEndTime,
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: isLoading
                              ? null
                              : saveAvailability,
                          child: isLoading
                              ? const CircularProgressIndicator()
                              : const Text(
                                  'Add Availability',
                                ),
                        ),
                      ),
                      const SizedBox(height: 25),
                      const Text(
                        'My Available Times',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child:
                            StreamBuilder<
                                QuerySnapshot>(
                          stream: _firestore
                              .collection(
                                'teachers',
                              )
                              .doc(teacherId)
                              .collection(
                                'availability',
                              )
                              .orderBy(
                                'createdAt',
                                descending:
                                    false,
                              )
                              .snapshots(),
                          builder: (
                            context,
                            snapshot,
                          ) {
                            if (snapshot
                                    .connectionState ==
                                ConnectionState
                                    .waiting) {
                              return const Center(
                                child:
                                    CircularProgressIndicator(),
                              );
                            }
                            if (snapshot.hasError) {
                              return Center(
                                child: Text(
                                  'Could not load availability.',
                                ),
                              );
                            }
                            final docs =
                                snapshot.data?.docs ??
                                    [];
                            if (docs.isEmpty) {
                              return const Center(
                                child: Text(
                                  'No availability added yet.',
                                ),
                              );
                            }
                            return ListView.builder(
                              itemCount:
                                  docs.length,
                              itemBuilder:
                                  (
                                context,
                                index,
                              ) {
                                final doc =
                                    docs[index];
                                final data =
                                    doc.data()
                                        as Map<
                                          String,
                                          dynamic>;
                                return Card(
                                  child: ListTile(
                                    leading:
                                        const Icon(
                                      Icons
                                          .calendar_month,
                                    ),
                                    title: Text(
                                      data['day'] ??
                                          '',
                                    ),
                                    subtitle:
                                        Text(
                                      '${data['startTime'] ?? ''}'
                                      ' - '
                                      '${data['endTime'] ?? ''}',
                                    ),
                                    trailing:
                                        IconButton(
                                      icon:
                                          const Icon(
                                        Icons
                                            .delete,
                                      ),
                                      onPressed: () {
                                        deleteAvailability(
                                          teacherId,
                                          doc.id,
                                        );
                                      },
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}