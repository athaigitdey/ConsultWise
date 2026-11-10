class AppointmentModel {
  final String id;
  final String studentId;
  final String teacherId;
  final String teacherName;
  final String studentName;
  final String date;
  final String time;
  final String status;
  final DateTime? createdAt;

  AppointmentModel({
    required this.id,
    required this.studentId,
    required this.teacherId,
    required this.teacherName,
    required this.studentName,
    required this.date,
    required this.time,
    required this.status,
    this.createdAt,
  });
}
