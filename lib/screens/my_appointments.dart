import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/appointment_provider.dart';
import '../models/appoinment_model.dart';
import 'chat_screen.dart';

class MyAppointments extends StatefulWidget {
  const MyAppointments({super.key});

  @override
  State<MyAppointments> createState() =>
      _MyAppointmentsState();
}
class _MyAppointmentsState
    extends State<MyAppointments> {
  int selectedSection = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      final auth =
          Provider.of<AuthProvider>(
        context,
        listen: false,
      );
      final user = auth.currentUser;
      if (user != null) {
        Provider.of<AppointmentProvider>(
          context,
          listen: false,
        ).loadStudentAppointments(
          user.uid,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Appointments',
        ),
      ),
      body: Consumer<AppointmentProvider>(
        builder:
            (context, provider, child) {
          if (provider.isLoading) {
            return const Center(
              child:
                  CircularProgressIndicator(),
            );
          }
          if (provider.errorMessage != null) {
            return Center(
              child: Padding(
                padding:
                    const EdgeInsets.all(20),
                child: Text(
                  provider.errorMessage!,
                  textAlign:
                      TextAlign.center,
                ),
              ),
            );
          }
          final pendingAppointments =
              provider.appointments
                  .where(
                    (appointment) =>
                        appointment.status
                            .toLowerCase() ==
                        'pending',
                  )
                  .toList();
          final acceptedAppointments =
              provider.appointments
                  .where(
                    (appointment) =>
                        appointment.status
                            .toLowerCase() ==
                        'accepted',
                  )
                  .toList();
          final rejectedAppointments =
              provider.appointments
                  .where(
                    (appointment) =>
                        appointment.status
                            .toLowerCase() ==
                        'rejected',
                  )
                  .toList();
          final sections = [
            {
              'title': 'Pending',
              'icon': Icons.pending_actions,
              'color': Colors.orange,
              'appointments':
                  pendingAppointments,
            },
            {
              'title': 'Accepted',
              'icon': Icons.check_circle,
              'color': Colors.green,
              'appointments':
                  acceptedAppointments,
            },
            {
              'title': 'Rejected',
              'icon': Icons.cancel,
              'color': Colors.red,
              'appointments':
                  rejectedAppointments,
            },
          ];
          final selected =
              sections[selectedSection];
          final appointments =
              selected['appointments']
                  as List<AppointmentModel>;
          final color =
              selected['color'] as Color;
          return Column(
            children: [
              const SizedBox(height: 12),
              Padding(
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 12,
                ),
                child: Row(
                  children: List.generate(
                    sections.length,
                    (index) {
                      final section =
                          sections[index];
                      final isSelected =
                          selectedSection ==
                              index;
                      final sectionColor =
                          section['color']
                              as Color;
                      final sectionAppointments =
                          section['appointments']
                              as List<
                                  AppointmentModel>;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              selectedSection =
                                  index;
                            });
                          },
                          child: Container(
                            margin:
                                const EdgeInsets
                                    .symmetric(
                              horizontal: 4,
                            ),
                            padding:
                                const EdgeInsets
                                    .symmetric(
                              vertical: 12,
                              horizontal: 4,
                            ),
                            decoration:
                                BoxDecoration(
                              color: isSelected
                                  ? sectionColor
                                  : sectionColor
                                      .withOpacity(
                                      0.10,
                                    ),
                              borderRadius:
                                  BorderRadius
                                      .circular(
                                12,
                              ),
                              border: Border.all(
                                color:
                                    sectionColor,
                              ),
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  section['icon']
                                      as IconData,
                                  color: isSelected
                                      ? Colors.white
                                      : sectionColor,
                                  size: 22,
                                ),

                                const SizedBox(
                                  height: 5,
                                ),

                                Text(
                                  section['title']
                                      as String,
                                  textAlign:
                                      TextAlign.center,
                                  style:
                                      TextStyle(
                                    color:
                                        isSelected
                                            ? Colors
                                                .white
                                            : sectionColor,
                                    fontWeight:
                                        FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),

                                const SizedBox(
                                  height: 3,
                                ),

                                Text(
                                  '${sectionAppointments.length}',
                                  style:
                                      TextStyle(
                                    color:
                                        isSelected
                                            ? Colors
                                                .white
                                            : sectionColor,
                                    fontWeight:
                                        FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: appointments.isEmpty
                    ? Center(
                        child: Text(
                          'No ${selected['title']} appointments.',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors
                                .grey
                                .shade600,
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () async {
                          final auth =
                              Provider.of<
                                  AuthProvider>(
                            context,
                            listen: false,
                          );
                          final user =
                              auth.currentUser;
                          if (user != null) {
                            await Provider.of<
                                AppointmentProvider>(
                              context,
                              listen: false,
                            ).loadStudentAppointments(
                              user.uid,
                            );
                          }
                        },
                        child: ListView.builder(
                          padding:
                              const EdgeInsets
                                  .all(16),
                          itemCount:
                              appointments
                                  .length,
                          itemBuilder:
                              (context, index) {
                            final appointment =
                                appointments[
                                    index];
                            return _buildAppointmentCard(
                              appointment,
                              color,
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
  Widget _buildAppointmentCard(
    AppointmentModel appointment,
    Color statusColor,
  ) {
    return Card(
      margin:
          const EdgeInsets.only(
        bottom: 12,
      ),
      elevation: 2,
      child: Padding(
        padding:
            const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Text(
              appointment.teacherName,
              style: const TextStyle(
                fontSize: 20,
                fontWeight:
                    FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.calendar_today,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  appointment.date,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.access_time,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  appointment.time,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor
                        .withOpacity(0.12),
                    borderRadius:
                        BorderRadius.circular(
                      20,
                    ),
                  ),
                  child: Text(
                    appointment.status,
                    style: TextStyle(
                      color: statusColor,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),
                ),
                const Spacer(),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChatScreen(
                          peerId: appointment.teacherId,
                          peerName: appointment.teacherName,
                          peerRole: 'Teacher',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.chat_bubble_outline, size: 16),
                  label: const Text('Message'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
