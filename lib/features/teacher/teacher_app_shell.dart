import 'package:material_ui/material_ui.dart';

import '../../core/network/api_config.dart';
import '../../core/localization/app_locale.dart';
import 'teacher_dashboard_page.dart';
import 'teacher_account_page.dart';
import 'teacher_exam_page.dart';
import 'teacher_repository.dart';

class TeacherAppShell extends StatefulWidget {
  const TeacherAppShell({
    super.key,
    this.repository = const ApiTeacherRepository(),
    this.examId,
    this.onCreateQuestion,
  });

  final TeacherRepository repository;
  final String? examId;
  final Future<void> Function(String examId, Map<String, dynamic> payload)?
  onCreateQuestion;

  @override
  State<TeacherAppShell> createState() => _TeacherAppShellState();
}

class _TeacherAppShellState extends State<TeacherAppShell> {
  int _index = 0;
  late Future<TeacherProfile> _profile = widget.repository.fetchProfile();

  @override
  Widget build(BuildContext context) {
    final icons = [
      (Icons.dashboard_outlined, context.tr('home')),
      (
        Icons.question_mark,
        localized(
          context,
          'Exam',
          '\u0627\u0644\u0627\u0645\u062a\u062d\u0627\u0646',
        ),
      ),
      (Icons.settings_outlined, context.tr('account')),
    ];
    return Scaffold(
      body: SafeArea(
        top: false,
        child: IndexedStack(
          index: _index,
          children: [
            TeacherDashboardPage(repository: widget.repository),
            TeacherExamPage(
              repository: widget.repository,
              examId: widget.examId,
              onCreateQuestion:
                  widget.onCreateQuestion ?? widget.repository.createQuestion,
            ),
            TeacherAccountPage(
              repository: widget.repository,
              onProfileChanged: (profile) {
                setState(() {
                  _profile = Future.value(profile);
                });
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Container(
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: const Color(0xFF293153),
            borderRadius: BorderRadius.circular(32),
          ),
          child: Row(
            children: [
              Expanded(
                child: FutureBuilder<TeacherProfile>(
                  future: _profile,
                  builder: (context, snapshot) {
                    final photo = snapshot.data?.photoUrl;
                    return Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundImage: photo == null
                              ? null
                              : NetworkImage(_absolutePhotoUrl(photo)),
                          child: photo == null
                              ? const Icon(Icons.person, size: 20)
                              : null,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            snapshot.data?.name ?? '',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              for (var i = 0; i < icons.length; i++)
                IconButton(
                  tooltip: icons[i].$2,
                  onPressed: () => setState(() => _index = i),
                  icon: Icon(icons[i].$1, color: Colors.white),
                  style: IconButton.styleFrom(
                    backgroundColor: _index == i
                        ? const Color(0xFF4A5899)
                        : null,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

String _absolutePhotoUrl(String photoUrl) =>
    photoUrl.startsWith('http') ? photoUrl : '${ApiConfig.baseUrl}$photoUrl';
