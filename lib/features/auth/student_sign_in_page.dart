import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_locale.dart';
import 'student_profile.dart';
import 'student_login_page.dart';
import 'teacher_sign_in_page.dart';

class StudentSignInPage extends StatefulWidget {
  const StudentSignInPage({
    super.key,
    required this.onRegister,
    required this.onLogin,
    required this.onGuest,
  });

  final Future<void> Function(StudentProfile profile, String password)
  onRegister;
  final Future<void> Function(String fullName, String password) onLogin;
  final Future<void> Function(String guestName) onGuest;

  @override
  State<StudentSignInPage> createState() => _StudentSignInPageState();
}

class _StudentSignInPageState extends State<StudentSignInPage> {
  static const _schools = [
    'مدرسة إسكان الجامعة الثانوية المختلطة',
    'مدرسة إبن طفيل الأساسية للبنين',
    'مدرسة رشيد طليع الأساسبة للبنين',
    'مدرسة ذوقان الهنداوي الأساسية للبنين',
    'مدرسة قيساريا الأساسية للبنات/ مسائي',
  ];
  static const _sections = ['أ', 'ب', 'ج', 'د', 'ه', 'و', 'ز'];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _school;
  String? _section;
  int _grade = 8;
  bool _hidePassword = true;
  bool _submitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      await widget.onRegister(
        StudentProfile(
          fullName: _nameController.text.trim().replaceAll(RegExp(r'\s+'), ' '),
          school: _school!,
          section: _section!,
          grade: _grade,
        ),
        _passwordController.text,
      );
      _passwordController.clear();
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: const Color(0xFF27448F),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(
                      Icons.school_rounded,
                      color: Colors.white,
                      size: 42,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'TIMSS',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      color: scheme.primary,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.tr('studentSignIn'),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.tr('createStudentSubtitle'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Card(
                    elevation: 0,
                    color: scheme.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                      side: BorderSide(color: scheme.outlineVariant),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(width < 380 ? 17 : 22),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _label(context.tr('fullName')),
                            TextFormField(
                              controller: _nameController,
                              keyboardType: TextInputType.text,
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              enableSuggestions: false,
                              decoration:
                                  _decoration(
                                    context.tr('fullNameHint'),
                                    Icons.person_outline,
                                  ).copyWith(
                                    helperText: context.tr('fullNameHelper'),
                                    helperMaxLines: 2,
                                    helperStyle: TextStyle(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                              validator: (value) {
                                final name = (value ?? '').trim();
                                if (name.isEmpty) {
                                  return context.tr('studentNameRequired');
                                }
                                if (!RegExp(
                                  r'^[\u0621-\u064A\u066E-\u06D3\u06FA-\u06FC\u064B-\u065F\s]+$',
                                ).hasMatch(name)) {
                                  return context.tr('nameArabicOnly');
                                }
                                final parts = name
                                    .split(RegExp(r'\s+'))
                                    .where((part) => part.isNotEmpty)
                                    .toList();
                                if (parts.length != 4) {
                                  return context.tr('enterFourNameParts');
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 15),
                            _label(context.tr('password')),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _hidePassword,
                              textInputAction: TextInputAction.next,
                              decoration:
                                  _decoration(
                                    context.tr('enterPassword'),
                                    Icons.lock_outline,
                                  ).copyWith(
                                    suffixIcon: IconButton(
                                      tooltip: _hidePassword
                                          ? context.tr('showPassword')
                                          : context.tr('hidePassword'),
                                      onPressed: () => setState(
                                        () => _hidePassword = !_hidePassword,
                                      ),
                                      icon: Icon(
                                        _hidePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                      ),
                                    ),
                                  ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return context.tr('passwordRequired');
                                }
                                if (value.length < 8) {
                                  return context.tr('passwordMinLength');
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 15),
                            _label(context.tr('grade')),
                            DropdownButtonFormField<int>(
                              initialValue: _grade,
                              decoration: _decoration(
                                context.tr('grade'),
                                Icons.class_outlined,
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: 4,
                                  child: Text(context.tr('grade4')),
                                ),
                                DropdownMenuItem(
                                  value: 8,
                                  child: Text(context.tr('grade8')),
                                ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _grade = value);
                                }
                              },
                            ),
                            const SizedBox(height: 15),
                            _label(context.tr('school')),
                            DropdownButtonFormField<String>(
                              initialValue: _school,
                              isExpanded: true,
                              decoration: _decoration(
                                context.tr('selectSchool'),
                                Icons.account_balance_outlined,
                              ),
                              items: _schools
                                  .map(
                                    (school) => DropdownMenuItem(
                                      value: school,
                                      child: Text(
                                        school,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        textDirection: TextDirection.rtl,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) =>
                                  setState(() => _school = value),
                              validator: (value) => value == null
                                  ? context.tr('selectSchool')
                                  : null,
                            ),
                            const SizedBox(height: 15),
                            _label(context.tr('section')),
                            DropdownButtonFormField<String>(
                              initialValue: _section,
                              decoration: _decoration(
                                context.tr('selectSection'),
                                Icons.groups_outlined,
                              ),
                              items: _sections
                                  .map(
                                    (section) => DropdownMenuItem(
                                      value: section,
                                      child: Text(section),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) =>
                                  setState(() => _section = value),
                              validator: (value) => value == null
                                  ? context.tr('selectSection')
                                  : null,
                            ),
                            const SizedBox(height: 22),
                            SizedBox(
                              height: 52,
                              child: FilledButton(
                                onPressed: _submitting ? null : _submit,
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF27448F),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                ),
                                child: Text(
                                  _submitting
                                      ? context.tr('creatingAccount')
                                      : context.tr('createStudentAccount'),
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextButton(
                              onPressed: _submitting
                                  ? null
                                  : () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => StudentLoginPage(
                                          onLogin: widget.onLogin,
                                        ),
                                      ),
                                    ),
                              child: Text(context.tr('alreadyHaveAccount')),
                            ),
                            const SizedBox(height: 4),
                            SizedBox(
                              height: 46,
                              child: OutlinedButton(
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => TeacherSignInPage(
                                      onStudentLogin: widget.onLogin,
                                    ),
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                ),
                                child: Text(context.tr('teacherSignIn')),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    context.tr('profileSavedOnDevice'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: _submitting ? null : _showGuestNameDialog,
                    style: TextButton.styleFrom(
                      foregroundColor: scheme.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                    ),
                    icon: const Icon(Icons.person_outline, size: 19),
                    label: Text(
                      context.tr('signInAsGuest'),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showGuestNameDialog() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(context.tr('guestNameTitle')),
        content: TextField(
          controller: controller,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            hintText: context.tr('guestNameHint'),
            prefixIcon: const Icon(Icons.person_outline),
          ),
          onSubmitted: (value) => Navigator.of(context).pop(value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: Text(context.tr('continue')),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty && mounted) {
      await widget.onGuest(name);
    }
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    ),
  );

  InputDecoration _decoration(String hint, IconData icon) {
    final scheme = Theme.of(context).colorScheme;
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, size: 20),
      filled: true,
      fillColor: scheme.surfaceContainerHighest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
      errorMaxLines: 2,
    );
  }
}
