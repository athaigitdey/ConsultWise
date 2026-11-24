import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/teacher_provider.dart';
import 'providers/appointment_provider.dart';
import 'providers/chat_provider.dart';
import 'screens/auth_gate.dart';
import 'screens/my_appointments.dart';
import 'screens/teacher_home.dart';
import 'screens/chat_screen.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  debugPrint('Background message received: ${message.messageId}');
  debugPrint('Title: ${message.notification?.title}');
  debugPrint('Body: ${message.notification?.body}');
}

void handleNotificationPayload(Map<String, dynamic> data) {
  final String type = data['type']?.toString() ?? '';
  final context = navigatorKey.currentContext;
  if (context == null) return;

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
  } else if (type == 'chat_message') {
    final peerId = data['senderId']?.toString() ?? '';
    final peerName = data['senderName']?.toString() ?? 'Chat';
    if (peerId.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            peerId: peerId,
            peerName: peerName,
          ),
        ),
      );
    }
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  const AndroidInitializationSettings androidInitializationSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  const InitializationSettings initializationSettings =
      InitializationSettings(
    android: androidInitializationSettings,
  );

  await flutterLocalNotificationsPlugin.initialize(
    settings: initializationSettings,
    onDidReceiveNotificationResponse: (NotificationResponse response) {
      debugPrint('Local notification tapped.');
      if (response.payload != null && response.payload!.isNotEmpty) {
        try {
          final data = jsonDecode(response.payload!) as Map<String, dynamic>;
          handleNotificationPayload(data);
        } catch (e) {
          debugPrint('Error decoding notification payload: $e');
        }
      }
    },
  );

  // Appointment notifications channel
  const AndroidNotificationChannel appointmentChannel =
      AndroidNotificationChannel(
    'appointment_notifications',
    'Appointment Notifications',
    description: 'Notifications for university appointments.',
    importance: Importance.high,
  );

  // Chat message notifications channel
  const AndroidNotificationChannel chatChannel = AndroidNotificationChannel(
    'chat_notifications',
    'Chat Notifications',
    description: 'Notifications for teacher-student messages.',
    importance: Importance.high,
  );

  final androidPlugin = flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  await androidPlugin?.createNotificationChannel(appointmentChannel);
  await androidPlugin?.createNotificationChannel(chatChannel);

  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  await FirebaseMessaging.instance.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );

  final token = await FirebaseMessaging.instance.getToken();
  debugPrint('FCM TOKEN: $token');

  // Foreground messages
  FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
    debugPrint('Foreground notification received!');
    final notification = message.notification;
    final data = message.data;
    final String type = data['type']?.toString() ?? '';
    final bool isChat = type == 'chat_message';

    final String title = notification?.title ??
        (isChat
            ? 'Message from ${data['senderName'] ?? 'Chat'}'
            : 'University Consultation');
    final String body = notification?.body ?? data['body']?.toString() ?? '';

    if (notification != null || (isChat && body.isNotEmpty)) {
      await flutterLocalNotificationsPlugin.show(
        id: notification?.hashCode ??
            DateTime.now().millisecondsSinceEpoch.remainder(100000),
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            isChat ? 'chat_notifications' : 'appointment_notifications',
            isChat ? 'Chat Notifications' : 'Appointment Notifications',
            channelDescription: isChat
                ? 'Notifications for teacher-student messages.'
                : 'Notifications for university appointments.',
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
        ),
        payload: jsonEncode(data),
      );
    }
  });

  // Background message tap (when app is in background and resumed)
  FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
    debugPrint('App opened from notification in background');
    handleNotificationPayload(message.data);
  });

  // Check if app was opened directly from terminated state via notification
  final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
  if (initialMessage != null) {
    Future.delayed(const Duration(milliseconds: 800), () {
      handleNotificationPayload(initialMessage.data);
    });
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => TeacherProvider()),
        ChangeNotifierProvider(create: (_) => AppointmentProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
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
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'University Consultation',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}
