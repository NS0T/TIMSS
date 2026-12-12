import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconify_flutter/iconify_flutter.dart';

import '../auth/student_profile.dart';
import 'change_password_page.dart';
import '../shared/timss_header.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.studentProfile,
    required this.onProfileUpdated,
    required this.onLogout,
    required this.themeMode,
    required this.notificationsEnabled,
    required this.showCountdown,
    required this.onThemeModeChanged,
    required this.onNotificationsChanged,
    required this.onShowCountdownChanged,
  });

  final StudentProfile studentProfile;
  final ValueChanged<StudentProfile> onProfileUpdated;
  final VoidCallback onLogout;
  final ThemeMode themeMode;
  final bool notificationsEnabled;
  final bool showCountdown;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<bool> onNotificationsChanged;
  final ValueChanged<bool> onShowCountdownChanged;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  static const _schools = [
    'مدرسة إسكان الجامعة الثانوية المختلطة',
    'مدرسة إبن طفيل الأساسية للبنين',
    'مدرسة رشيد طليع الأساسبة للبنين',
    'مدرسة ذوقان الهنداوي الأساسية للبنين',
    'مدرسة قيساريا الأساسية للبنات/ مسائي',
  ];
  static const _sections = ['أ', 'ب', 'ج', 'د', 'ه', 'و', 'ز'];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late String _school;
  late String _section;
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.studentProfile.fullName,
    );
    _school = widget.studentProfile.school;
    _section = widget.studentProfile.section;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _cancelEditing() {
    setState(() {
      _nameController.text = widget.studentProfile.fullName;
      _school = widget.studentProfile.school;
      _section = widget.studentProfile.section;
      _editing = false;
    });
  }

  void _saveChanges() {
    if (!_formKey.currentState!.validate()) return;
    widget.onProfileUpdated(
      StudentProfile(
        fullName: _nameController.text.trim().replaceAll(RegExp(r'\s+'), ' '),
        school: _school,
        section: _section,
      ),
    );
    setState(() => _editing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Student details saved on this device.')),
    );
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'You will need to enter your student details again next time.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (shouldLogout == true) widget.onLogout();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final foreground = isDark ? Colors.white : Colors.black;
    final panelColor = isDark
        ? const Color(0xFF292E40)
        : const Color(0xFFD9D9D9);

    return Scaffold(
      appBar: const TimssHeader(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Settings', style: _titleStyle(foreground)),
            const SizedBox(height: 12),
            const Center(child: _ProfilePlaceholder()),
            const SizedBox(height: 12),
            Form(
              key: _formKey,
              child: Column(
                children: [
                  _profileField(
                    label: 'Name',
                    value: widget.studentProfile.fullName,
                    panelColor: panelColor,
                    foreground: foreground,
                    editor: TextFormField(
                      controller: _nameController,
                      keyboardType: TextInputType.text,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: _editDecoration(
                        'Enter the four-part name in Arabic',
                      ),
                      validator: (value) {
                        final name = (value ?? '').trim();
                        if (name.isEmpty) return 'Student name is required';
                        if (!RegExp(
                          r'^[\u0621-\u064A\u066E-\u06D3\u06FA-\u06FC\u064B-\u065F\s]+$',
                        ).hasMatch(name))
                          return 'Write the name in Arabic only';
                        final parts = name
                            .split(RegExp(r'\s+'))
                            .where((part) => part.isNotEmpty)
                            .toList();
                        if (parts.length != 4)
                          return 'Enter exactly four name parts';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(height: 7),
                  _profileField(
                    label: 'School',
                    value: widget.studentProfile.school,
                    panelColor: panelColor,
                    foreground: foreground,
                    editor: DropdownButtonFormField<String>(
                      value: _school,
                      isExpanded: true,
                      decoration: _editDecoration('Select your school'),
                      items: _schools
                          .map(
                            (school) => DropdownMenuItem(
                              value: school,
                              child: Text(
                                school,
                                textDirection: TextDirection.rtl,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => _school = value);
                      },
                      validator: (value) =>
                          value == null ? 'Select your school' : null,
                    ),
                  ),
                  const SizedBox(height: 7),
                  _profileField(
                    label: 'Section',
                    value: widget.studentProfile.section,
                    panelColor: panelColor,
                    foreground: foreground,
                    editor: DropdownButtonFormField<String>(
                      value: _section,
                      decoration: _editDecoration('Select your section'),
                      items: _sections
                          .map(
                            (section) => DropdownMenuItem(
                              value: section,
                              child: Text(section),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => _section = value);
                      },
                      validator: (value) =>
                          value == null ? 'Select your section' : null,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: _editing
                  ? Wrap(
                      spacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: _saveChanges,
                          icon: const Icon(Icons.save_outlined, size: 18),
                          label: const Text('Save changes'),
                        ),
                        TextButton(
                          onPressed: _cancelEditing,
                          child: const Text('Cancel'),
                        ),
                      ],
                    )
                  : OutlinedButton.icon(
                      onPressed: () => setState(() => _editing = true),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit details'),
                    ),
            ),
            const SizedBox(height: 4),
            Center(
              child: TextButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ChangePasswordPage(),
                  ),
                ),
                icon: const Icon(Icons.lock_reset_outlined, size: 19),
                label: const Text('Change password'),
              ),
            ),
            const SizedBox(height: 13),
            _SettingsRow(
              label: 'Theme:',
              panelColor: panelColor,
              foreground: foreground,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(width: 22, height: 22, child: Iconify(_sunIcon)),
                  Switch(
                    value: widget.themeMode == ThemeMode.dark,
                    activeColor: Colors.white,
                    activeTrackColor: const Color(0xFF1E2A6D),
                    onChanged: (isDark) => widget.onThemeModeChanged(
                      isDark ? ThemeMode.dark : ThemeMode.light,
                    ),
                  ),
                  SizedBox(width: 22, height: 22, child: Iconify(_moonIcon)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _SettingsRow(
              label: 'Show countdown during exams:',
              panelColor: panelColor,
              foreground: foreground,
              trailing: Switch(
                value: widget.showCountdown,
                activeColor: Colors.white,
                activeTrackColor: const Color(0xFF1E2A6D),
                onChanged: widget.onShowCountdownChanged,
              ),
            ),
            const SizedBox(height: 16),
            _SettingsRow(
              label: 'Get Notifications:',
              panelColor: panelColor,
              foreground: foreground,
              trailing: Switch(
                value: widget.notificationsEnabled,
                activeColor: Colors.white,
                activeTrackColor: const Color(0xFF1E2A6D),
                onChanged: widget.onNotificationsChanged,
              ),
            ),
            const SizedBox(height: 16),
            _SettingsRow(
              label: 'Language:',
              panelColor: panelColor,
              foreground: foreground,
              trailing: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF172260),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Text(
                  'English',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _confirmLogout,
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Log out'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFB3261E),
                  side: const BorderSide(color: Color(0xFFB3261E)),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _profileField({
    required String label,
    required String value,
    required Color panelColor,
    required Color foreground,
    required Widget editor,
  }) {
    if (_editing) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
        decoration: BoxDecoration(
          color: panelColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 58,
              child: Text(
                label,
                style: TextStyle(
                  color: foreground,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(child: editor),
          ],
        ),
      );
    }
    return _ProfileField(
      label: label,
      value: value,
      panelColor: panelColor,
      foreground: foreground,
    );
  }

  InputDecoration _editDecoration(String hint) => InputDecoration(
    hintText: hint,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(9)),
    errorMaxLines: 2,
  );

  TextStyle _titleStyle(Color color) => GoogleFonts.roboto(
    color: color,
    fontSize: 30,
    fontWeight: FontWeight.w800,
  );
}

class _ProfilePlaceholder extends StatelessWidget {
  const _ProfilePlaceholder();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        width: 64,
        height: 64,
        padding: const EdgeInsets.all(13),
        decoration: const BoxDecoration(
          color: Color(0xFF354A95),
          shape: BoxShape.circle,
        ),
        child: Iconify(_profileIcon),
      ),
      const SizedBox(height: 5),
      const Text(
        'Student profile',
        style: TextStyle(fontSize: 11, color: Color(0xFF27448F)),
      ),
    ],
  );
}

class _ProfileField extends StatelessWidget {
  const _ProfileField({
    required this.label,
    required this.value,
    required this.panelColor,
    required this.foreground,
  });
  final String label;
  final String value;
  final Color panelColor;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    decoration: BoxDecoration(
      color: panelColor,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label: ',
          style: TextStyle(color: foreground, fontWeight: FontWeight.w600),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(color: foreground),
            textDirection: label == 'School' ? TextDirection.rtl : null,
          ),
        ),
      ],
    ),
  );
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.label,
    required this.panelColor,
    required this.foreground,
    required this.trailing,
  });
  final String label;
  final Color panelColor;
  final Color foreground;
  final Widget trailing;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: panelColor,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: TextStyle(color: foreground, fontSize: 16)),
        ),
        trailing,
      ],
    ),
  );
}

const _profileIcon =
    '<svg viewBox="0 0 24 24" fill="#FFFFFF"><circle cx="12" cy="8" r="4"/><path d="M4 21c0-4.4 3.6-7 8-7s8 2.6 8 7z"/></svg>';
const _sunIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#6B7280" stroke-width="1.8"><circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/></svg>';
const _moonIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#6B7280" stroke-width="1.8"><path d="M21 14.5A9 9 0 0 1 9.5 3 9 9 0 1 0 21 14.5z"/></svg>';
