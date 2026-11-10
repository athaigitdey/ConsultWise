import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/teacher_provider.dart';
import 'providers/appointment_provider.dart';
import 'screens/auth_gate.dart';
import 'screens/my_appointments.dart';
import 'screens/teacher_home.dart';

final FlutterLocalNotificationsPlugin
    flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
  RemoteMessage message,
) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  debugPrint(
    'Background message received: ${message.messageId}',
  );
  debugPrint(
    'Title: ${message.notification?.title}',
  );
  debugPrint(
    'Body: ${message.notification?.body}',
  );
}
void handleNotificationTap(
  BuildContext context,
  Map<String, dynamic> data,
) {
  final String type =
      data['type']?.toString() ?? '';

  if (type == 'appointment_status') {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const MyAppointments(),
      ),
    );
  } else if (type == 'new_appointment') {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const TeacherHome(),
      ),
    );
  }
}
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  const AndroidInitializationSettings
      androidInitializationSettings =
      AndroidInitializationSettings(
    '@mipmap/ic_launcher',
  );
  const InitializationSettings
      initializationSettings =
      InitializationSettings(
    android: androidInitializationSettings,
  );
  await flutterLocalNotificationsPlugin.initialize(
    settings: initializationSettings,
    onDidReceiveNotificationResponse:
        (NotificationResponse response) {
      debugPrint(
        'Local notification tapped.',
      );
      debugPrint(
        'Payload: ${response.payload}',
      );
    },
  );
  const AndroidNotificationChannel channel =
      AndroidNotificationChannel(
    'appointment_notifications',
    'Appointment Notifications',
    description:
        'Notifications for university appointments.',
    importance: Importance.high,
  );
  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);
  FirebaseMessaging.onBackgroundMessage(
    firebaseMessagingBackgroundHandler,
  );
  await FirebaseMessaging.instance.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );
  final token =
      await FirebaseMessaging.instance.getToken();
  debugPrint(
    'FCM TOKEN: $token',
  );
  FirebaseMessaging.onMessage.listen(
    (RemoteMessage message) async {
      debugPrint(
        'Foreground notification received!',
      );
      debugPrint(
        'Title: ${message.notification?.title}',
      );
      debugPrint(
        'Body: ${message.notification?.body}',
      );
      final notification =
          message.notification;
      if (notification != null) {
        await flutterLocalNotificationsPlugin.show(
          id: notification.hashCode,
          title: notification.title ??
              'University Consultation',
          body: notification.body ?? '',
          notificationDetails:
              const NotificationDetails(
            android:
                AndroidNotificationDetails(
              'appointment_notifications',
              'Appointment Notifications',
              channelDescription:
                  'Notifications for university appointments.',
              importance: Importance.high,
              priority: Priority.high,
              icon: '@mipmap/ic_launcher',
            ),
          ),
          payload:
              message.data['type']?.toString(),
        );
      }
    },
  );
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => TeacherProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => AppointmentProvider(),
        ),
      ],
      child: const ConsultationApp(),
    ),
  );
}
class ConsultationApp extends StatelessWidget {
  const ConsultationApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'University Consultation',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
        ),
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}
