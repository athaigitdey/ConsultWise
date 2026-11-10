import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'student_home.dart';
import 'teacher_home.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() =>
      _RegisterScreenState();
}
class _RegisterScreenState
    extends State<RegisterScreen> {
  final TextEditingController nameController =
      TextEditingController();
  final TextEditingController emailController =
      TextEditingController();
  final TextEditingController passwordController =
      TextEditingController();
  final TextEditingController rollController =
      TextEditingController();
  final TextEditingController seriesController =
      TextEditingController();
  final TextEditingController departmentController =
      TextEditingController();
  String selectedRole = 'Student';
  bool isLoading = false;

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    rollController.dispose();
    seriesController.dispose();
    departmentController.dispose();
    super.dispose();
  }
  Future<void> register() async {
    if (nameController.text.trim().isEmpty ||
        emailController.text.trim().isEmpty ||
        passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please fill in all required fields.',
          ),
        ),
      );
      return;
    }
    if (selectedRole == 'Student') {
      if (rollController.text.trim().isEmpty ||
          seriesController.text.trim().isEmpty ||
          departmentController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Please fill in Roll, Series and Department.',
            ),
          ),
        );
        return;
      }
    }
    if (passwordController.text.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Password must be at least 6 characters.',
          ),
        ),
      );
      return;
    }
    setState(() {
      isLoading = true;
    });
    final auth = Provider.of<AuthProvider>(
      context,
      listen: false,
    );
    final success = await auth.register(
      nameController.text,
      emailController.text,
      passwordController.text,
      selectedRole,
      roll: selectedRole == 'Student'
          ? rollController.text
          : '',
      series: selectedRole == 'Student'
          ? seriesController.text
          : '',
      department:
          departmentController.text,
    );
    if (!mounted) return;
    setState(() {
      isLoading = false;
    });
    if (success) {
      if (selectedRole == 'Teacher') {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => const TeacherHome(),
          ),
          (route) => false,
        );
      } else {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => const StudentHome(),
          ),
          (route) => false,
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            auth.errorMessage ??
                'Registration failed.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isStudent =
        selectedRole == 'Student';
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Create Account',
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            children: [
              const Icon(
                Icons.person_add,
                size: 70,
                color: Colors.blue,
              ),
              const SizedBox(height: 20),
              const Text(
                'Register',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 30),
              TextField(
                controller: nameController,
                decoration:
                    const InputDecoration(
                  labelText: 'Full Name',
                  border:
                      OutlineInputBorder(),
                  prefixIcon:
                      Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: emailController,
                keyboardType:
                    TextInputType.emailAddress,
                decoration:
                    const InputDecoration(
                  labelText: 'Email',
                  border:
                      OutlineInputBorder(),
                  prefixIcon:
                      Icon(Icons.email),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration:
                    const InputDecoration(
                  labelText: 'Password',
                  border:
                      OutlineInputBorder(),
                  prefixIcon:
                      Icon(Icons.lock),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: selectedRole,
                decoration:
                    const InputDecoration(
                  labelText: 'Role',
                  border:
                      OutlineInputBorder(),
                  prefixIcon:
                      Icon(Icons.people),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'Student',
                    child: Text('Student'),
                  ),
                  DropdownMenuItem(
                    value: 'Teacher',
                    child: Text('Teacher'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      selectedRole = value;
                    });
                  }
                },
              ),
              if (isStudent) ...[
                const SizedBox(height: 16),
                TextField(
                  controller: rollController,
                  keyboardType:
                      TextInputType.number,
                  decoration:
                      const InputDecoration(
                    labelText: 'Roll',
                    border:
                        OutlineInputBorder(),
                    prefixIcon:
                        Icon(Icons.badge),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: seriesController,
                  decoration:
                      const InputDecoration(
                    labelText: 'Series',
                    hintText:
                        'Example: 2024',
                    border:
                        OutlineInputBorder(),
                    prefixIcon:
                        Icon(Icons.class_),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller:
                      departmentController,
                  decoration:
                      const InputDecoration(
                    labelText: 'Department',
                    hintText:
                        'Example: CSE',
                    border:
                        OutlineInputBorder(),
                    prefixIcon:
                        Icon(Icons.school),
                  ),
                ),
              ],
              if (!isStudent) ...[
                const SizedBox(height: 16),
                TextField(
                  controller:
                      departmentController,
                  decoration:
                      const InputDecoration(
                    labelText: 'Department',
                    hintText:
                        'Example: CSE',
                    border:
                        OutlineInputBorder(),
                    prefixIcon:
                        Icon(Icons.school),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed:
                      isLoading
                          ? null
                          : register,
                  child: isLoading
                      ? const CircularProgressIndicator()
                      : const Text(
                          'Register',
                          style:
                              TextStyle(
                            fontSize: 18,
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