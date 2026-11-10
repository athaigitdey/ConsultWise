import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/teacher_provider.dart';
import 'teacher_profile.dart';

class TeacherSearch extends StatefulWidget {
  const TeacherSearch({super.key});

  @override
  State<TeacherSearch> createState() =>
      _TeacherSearchState();
}
class _TeacherSearchState
    extends State<TeacherSearch> {

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      Provider.of<TeacherProvider>(
        context,
        listen: false,
      ).loadTeachers();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Find Teacher'),
      ),
      body: Consumer<TeacherProvider>(
        builder: (context, provider, child) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [     
                TextField(
                  onChanged: provider.searchTeacher,
                  decoration: const InputDecoration(
                    hintText:
                        'Search teacher or department',
                    prefixIcon:
                        Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                if (provider.isLoading)
                  const Expanded(
                    child: Center(
                      child:
                          CircularProgressIndicator(),
                    ),
                  )
                else if (provider.errorMessage != null)
                  Expanded(
                    child: Center(
                      child: Text(
                        provider.errorMessage!,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else if (provider.teachers.isEmpty)
                  const Expanded(
                    child: Center(
                      child: Text(
                        'No teachers found.',
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.builder(
                      itemCount:
                          provider.teachers.length,
                      itemBuilder:
                          (context, index) {
                        final teacher =
                            provider.teachers[index];
                        return Card(
                          child: ListTile(
                            leading: const CircleAvatar(
                              child: Icon(
                                Icons.person,
                              ),
                            ),
                            title: Text(
                              teacher.name,
                            ),
                            subtitle: Text(
                              '${teacher.department} • '
                              '${teacher.position}',
                            ),
                            trailing:
                                const Icon(
                              Icons.arrow_forward_ios,
                              size: 16,
                            ),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      TeacherProfile(
                                    teacher: teacher,
                                  ),
                                ),
                              );
                            },
                          ),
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