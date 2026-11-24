import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../providers/auth_provider.dart';
import 'login_screen.dart';
import 'student_home.dart';
import 'teacher_home.dart';
import 'verify_email_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Firebase is checking the login state
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const LoginScreen();
        }
        final user = snapshot.data!;
        // Ensure device FCM token is stored for notifications
        WidgetsBinding.instance.addPostFrameCallback((_) {
          Provider.of<AuthProvider>(context, listen: false).saveFcmToken();
        });
        if (!user.emailVerified) {
          return const VerifyEmailScreen();
        }
        return FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get(),
          builder: (context, roleSnapshot) {
            if (roleSnapshot.connectionState ==
                ConnectionState.waiting) {
              return const Scaffold(
                body: Center(
                  child: CircularProgressIndicator(),
                ),
              );
            }
            if (!roleSnapshot.hasData ||
                !roleSnapshot.data!.exists) {
              return const LoginScreen();
            }
            final data =
                roleSnapshot.data!.data()
                    as Map<String, dynamic>;
            final role =
                data['role']?.toString().toLowerCase();
            if (role == 'teacher') {
              return const TeacherHome();
            }
            if (role == 'student') {
              return const StudentHome();
            }
            return const LoginScreen();
          },
        );
      },
    );
  }
}
