import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../providers/auth_provider.dart';
import '../providers/chat_provider.dart';
import 'login_screen.dart';
import 'teacher_availability.dart';
import 'chat_list_screen.dart';
import 'chat_screen.dart';

class TeacherHome extends StatefulWidget {
  const TeacherHome({super.key});

  @override
  State<TeacherHome> createState() => _TeacherHomeState();
}
class _TeacherHomeState extends State<TeacherHome> {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;
  bool isLoading = true;
  String? teacherId;
  String teacherName = 'Teacher';
  String selectedStatus = 'Pending';
  List<QueryDocumentSnapshot<Map<String, dynamic>>>
      appointments = [];
  final List<String> statuses = [
    'Pending',
    'Accepted',
    'Rejected',
  ];

  @override
  void initState() {
    super.initState();
    loadTeacherAndAppointments();
  }
  Future<void> loadTeacherAndAppointments() async {
    final auth = Provider.of<AuthProvider>(
      context,
      listen: false,
    );
    final user = auth.currentUser;
    if (user == null) {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
      return;
    }
    try {
      final teacherSnapshot = await _firestore
          .collection('teachers')
          .where('email', isEqualTo: user.email)
          .limit(1)
          .get();
      if (teacherSnapshot.docs.isEmpty) {
        if (!mounted) return;
        setState(() {
          isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Teacher profile not found in Firestore.',
            ),
          ),
        );
        return;
      }
      final teacherDocument =
          teacherSnapshot.docs.first;
      teacherId = teacherDocument.id;
      final teacherData = teacherDocument.data();
      teacherName = teacherData['name'] ?? 'Teacher';
      final appointmentSnapshot = await _firestore
          .collection('appointments')
          .where('teacherId', isEqualTo: teacherId)
          .get();
      final loadedAppointments =
          appointmentSnapshot.docs.toList();
      loadedAppointments.sort((a, b) {
        final aCreatedAt = a.data()['createdAt'];
        final bCreatedAt = b.data()['createdAt'];
        final DateTime? aDate =
            aCreatedAt is Timestamp
                ? aCreatedAt.toDate()
                : null;
        final DateTime? bDate =
            bCreatedAt is Timestamp
                ? bCreatedAt.toDate()
                : null;
        if (aDate == null && bDate == null) {
          return 0;
        }
        if (aDate == null) {
          return 1;
        }
        if (bDate == null) {
          return -1;
        }
        return bDate.compareTo(aDate);
      });
      if (!mounted) return;
      setState(() {
        appointments = loadedAppointments;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not load appointments: $e',
          ),
        ),
      );
    }
  }
  List<QueryDocumentSnapshot<Map<String, dynamic>>>
      get filteredAppointments {
    return appointments.where((appointment) {
      final status =
          appointment.data()['status'] ?? 'Pending';
      return status == selectedStatus;
    }).toList();
  }
  int countForStatus(String status) {
    return appointments.where((appointment) {
      return (appointment.data()['status'] ?? 'Pending') ==
          status;
    }).length;
  }
  Future<void> updateStatus(
    String appointmentId,
    String status,
  ) async {
    try {
      await _firestore
          .collection('appointments')
          .doc(appointmentId)
          .update({
        'status': status,
        'statusNotificationStatus': 'pending',
      });
      await loadTeacherAndAppointments();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Appointment $status.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not update appointment.',
          ),
        ),
      );
    }
  }
  Future<Map<String, dynamic>?> getStudentInfo(
    String studentId,
  ) async {
    try {
      final document = await _firestore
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
  void showStudentInfo(String studentId) async {
    final student = await getStudentInfo(studentId);
    if (!mounted) return;
    if (student == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Student information not found.',
          ),
        ),
      );
      return;
    }
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text(
            'Student Information',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'Name: ${student['name'] ?? ''}',
                ),
                const SizedBox(height: 8),
                Text(
                  'Email: ${student['email'] ?? ''}',
                ),
                const SizedBox(height: 8),
                Text(
                  'Roll: ${student['roll'] ?? ''}',
                ),
                const SizedBox(height: 8),
                Text(
                  'Series: ${student['series'] ?? ''}',
                ),
                const SizedBox(height: 8),
                Text(
                  'Department: ${student['department'] ?? ''}',
                ),
              ],
            ),
          ),
          actions: [
            TextButton.icon(
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatScreen(
                      peerId: studentId,
                      peerName: student['name'] ?? 'Student',
                      peerRole: 'Student',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.chat),
              label: const Text('Message'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }
  Future<void> logout() async {
    final auth = Provider.of<AuthProvider>(
      context,
      listen: false,
    );
    await auth.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
      (route) => false,
    );
  }
  Color getStatusColor(String status) {
    switch (status) {
      case 'Accepted':
        return Colors.green;
      case 'Rejected':
        return Colors.red;
      case 'Pending':
      default:
        return Colors.orange;
    }
  }
  IconData getStatusIcon(String status) {
    switch (status) {
      case 'Accepted':
        return Icons.check_circle;
      case 'Rejected':
        return Icons.cancel;
      case 'Pending':
      default:
        return Icons.pending;
    }
  }
  Widget buildStatusSection(String status) {
    final isSelected = selectedStatus == status;
    final color = getStatusColor(status);
    final count = countForStatus(status);

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            selectedStatus = status;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(
            horizontal: 4,
          ),
          padding: const EdgeInsets.symmetric(
            vertical: 12,
            horizontal: 4,
          ),
          decoration: BoxDecoration(
            color: isSelected
                ? color.withValues(alpha: 0.12)
                : Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? color
                  : Colors.grey.withValues(alpha: 0.25),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Text(
                status,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected
                      ? FontWeight.bold
                      : FontWeight.w500,
                  color: isSelected
                      ? color
                      : Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.color,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                count.toString(),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  Widget buildEmptySection() {
    String message;
    switch (selectedStatus) {
      case 'Accepted':
        message = 'No accepted appointments yet.';
        break;
      case 'Rejected':
        message = 'No rejected appointments yet.';
        break;
      default:
        message = 'No pending appointment requests.';
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 100),
        Icon(
          Icons.event_available,
          size: 65,
          color: Colors.grey.shade400,
        ),
        const SizedBox(height: 15),
        Center(
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.grey,
            ),
          ),
        ),
      ],
    );
  }
  Widget buildAppointmentCard(
    QueryDocumentSnapshot<Map<String, dynamic>>
        appointment,
  ) {
    final data = appointment.data();
    final studentName =
        data['studentName'] ?? 'Student';
    final studentId =
        data['studentId'] ?? '';
    final date = data['date'] ?? '';
    final time = data['time'] ?? '';
    final status = data['status'] ?? 'Pending';
    final statusColor = getStatusColor(status);
    return Card(
      margin: const EdgeInsets.only(
        bottom: 14,
      ),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor:
                      Colors.blue.withValues(alpha: 0.1),
                  child: const Icon(
                    Icons.person,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    studentName,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(
                      alpha: 0.12,
                    ),
                    borderRadius:
                        BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        getStatusIcon(status),
                        size: 15,
                        color: statusColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        status,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius:
                    BorderRadius.circular(10),
                color: Colors.grey.withValues(
                  alpha: 0.08,
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today,
                        size: 19,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          date,
                          style: const TextStyle(
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.access_time,
                        size: 19,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          time,
                          style: const TextStyle(
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: studentId.isEmpty
                    ? null
                    : () {
                        showStudentInfo(studentId);
                      },
                icon: const Icon(
                  Icons.person_search,
                ),
                label: const Text(
                  'View Student Information',
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: studentId.isEmpty
                    ? null
                    : () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatScreen(
                              peerId: studentId,
                              peerName: studentName,
                              peerRole: 'Student',
                            ),
                          ),
                        );
                      },
                icon: const Icon(
                  Icons.chat_bubble_outline,
                  color: Colors.blue,
                ),
                label: const Text('Message Student'),
              ),
            ),
            if (status == 'Pending') ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        updateStatus(
                          appointment.id,
                          'Accepted',
                        );
                      },
                      icon: const Icon(
                        Icons.check,
                      ),
                      label: const Text('Accept'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        updateStatus(
                          appointment.id,
                          'Rejected',
                        );
                      },
                      icon: const Icon(
                        Icons.close,
                      ),
                      label: const Text('Reject'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayedAppointments =
        filteredAppointments;
    return Scaffold(
      appBar: AppBar(
        title: Text('$teacherName Dashboard'),
        actions: [
          StreamBuilder<int>(
            stream: Provider.of<ChatProvider>(context, listen: false)
                .getUnreadChatsCountStream(
                    Provider.of<AuthProvider>(context, listen: false)
                            .currentUser
                            ?.uid ??
                        ''),
            builder: (context, snapshot) {
              final unreadCount = snapshot.data ?? 0;
              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chat_bubble_outline),
                    tooltip: 'Messages & Notifications',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ChatListScreen(),
                        ),
                      );
                    },
                  ),
                  if (unreadCount > 0)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        child: Text(
                          '$unreadCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: logout,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              16,
              16,
              16,
              8,
            ),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.schedule),
                label: const Text(
                  'Manage Availability',
                  style: TextStyle(fontSize: 16),
                ),
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const TeacherAvailability(),
                    ),
                  );
                  if (mounted) {
                    loadTeacherAndAppointments();
                  }
                },
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              10,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.event_note,
                  size: 24,
                ),
                SizedBox(width: 8),
                Text(
                  'Appointment Requests',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 4,
            ),
            child: Row(
              children: statuses
                  .map(buildStatusSection)
                  .toList(),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: RefreshIndicator(
              onRefresh: loadTeacherAndAppointments,
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : displayedAppointments.isEmpty
                      ? buildEmptySection()
                      : ListView.builder(
                          physics:
                              const AlwaysScrollableScrollPhysics(),
                          padding:
                              const EdgeInsets.all(16),
                          itemCount:
                              displayedAppointments.length,
                          itemBuilder: (context, index) {
                            final appointment =
                                displayedAppointments[index];
                            return buildAppointmentCard(
                              appointment,
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }
}
