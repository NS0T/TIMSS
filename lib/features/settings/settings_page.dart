import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconify_flutter/iconify_flutter.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/network/api_config.dart';
import '../../core/localization/app_locale.dart';
import '../auth/auth_repository.dart';
import '../auth/student_profile.dart';
import '../auth/student_repository.dart';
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
    this.isGuest = false,
  });

  final StudentProfile studentProfile;
  final bool isGuest;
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
  bool _uploadingPhoto = false;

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

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      final profile = await StudentRepository().updateProfile(
        StudentProfile(
          fullName: _nameController.text.trim().replaceAll(RegExp(r'\s+'), ' '),
          school: _school,
          section: _section,
          grade: widget.studentProfile.grade,
          photoUrl: widget.studentProfile.photoUrl,
        ),
      );
      widget.onProfileUpdated(profile);
      if (!mounted) return;
      setState(() => _editing = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Student details saved.')));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  Future<void> _pickPhoto() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      imageQuality: 85,
    );
    if (image == null) return;
    setState(() => _uploadingPhoto = true);
    try {
      await AuthRepository().uploadStudentPhoto(await image.readAsBytes());
      final profile = await const StudentRepository().fetchProfile();
      widget.onProfileUpdated(profile);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  Future<void> _confirmLogout() async {
    final isGuest = widget.isGuest;
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          isGuest
              ? localized(context, 'Exit guest mode?', 'الخروج من وضع الضيف؟')
              : 'Log out?',
        ),
        content: Text(
          isGuest
              ? localized(
                  context,
                  'Your guest results and saved progress on this device will be removed.',
                  'سيتم حذف نتائج الضيف والتقدم المحفوظ على هذا الجهاز.',
                )
              : 'You will need to enter your student details again next time.',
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
    final locale = AppLocaleScope.of(context);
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
            Text(context.tr('settings'), style: _titleStyle(foreground)),
            const SizedBox(height: 12),
            if (widget.isGuest) ...[
              _GuestAccountPanel(
                panelColor: panelColor,
                foreground: foreground,
              ),
              const SizedBox(height: 13),
            ] else ...[
              Center(
                child: _ProfilePlaceholder(
                  photoUrl: widget.studentProfile.photoUrl,
                  uploading: _uploadingPhoto,
                  onChangePhoto: _pickPhoto,
                ),
              ),
              const SizedBox(height: 12),
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    _profileField(
                      label: context.tr('name'),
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
                          ).hasMatch(name)) {
                            return 'Write the name in Arabic only';
                          }
                          final parts = name
                              .split(RegExp(r'\s+'))
                              .where((part) => part.isNotEmpty)
                              .toList();
                          if (parts.length != 4) {
                            return 'Enter exactly four name parts';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(height: 7),
                    _profileField(
                      label: context.tr('school'),
                      value: widget.studentProfile.school,
                      panelColor: panelColor,
                      foreground: foreground,
                      editor: DropdownButtonFormField<String>(
                        initialValue: _school,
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
                      label: context.tr('section'),
                      value: widget.studentProfile.section,
                      panelColor: panelColor,
                      foreground: foreground,
                      editor: DropdownButtonFormField<String>(
                        initialValue: _section,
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
                            label: Text(context.tr('saveChanges')),
                          ),
                          TextButton(
                            onPressed: _cancelEditing,
                            child: Text(context.tr('cancel')),
                          ),
                        ],
                      )
                    : OutlinedButton.icon(
                        onPressed: () => setState(() => _editing = true),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: Text(context.tr('editDetails')),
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
                  label: Text(context.tr('changePassword')),
                ),
              ),
            ],
            const SizedBox(height: 13),
            _SettingsRow(
              label: '${context.tr('theme')}:',
              panelColor: panelColor,
              foreground: foreground,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(width: 22, height: 22, child: Iconify(_sunIcon)),
                  Switch(
                    value: widget.themeMode == ThemeMode.dark,
                    activeThumbColor: Colors.white,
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
              label: '${context.tr('showCountdown')}:',
              panelColor: panelColor,
              foreground: foreground,
              trailing: Switch(
                value: widget.showCountdown,
                activeThumbColor: Colors.white,
                activeTrackColor: const Color(0xFF1E2A6D),
                onChanged: widget.onShowCountdownChanged,
              ),
            ),
            const SizedBox(height: 16),
            _SettingsRow(
              label: '${context.tr('notifications')}:',
              panelColor: panelColor,
              foreground: foreground,
              trailing: Switch(
                value: widget.notificationsEnabled,
                activeThumbColor: Colors.white,
                activeTrackColor: const Color(0xFF1E2A6D),
                onChanged: widget.onNotificationsChanged,
              ),
            ),
            const SizedBox(height: 16),
            _SettingsRow(
              label: '${context.tr('language')}:',
              panelColor: panelColor,
              foreground: foreground,
              trailing: DropdownButton<AppLanguage>(
                value: locale.language,
                underline: const SizedBox.shrink(),
                onChanged: (language) {
                  if (language != null) locale.onLanguageChanged(language);
                },
                items: [
                  DropdownMenuItem(
                    value: AppLanguage.english,
                    child: Text(context.tr('english')),
                  ),
                  DropdownMenuItem(
                    value: AppLanguage.arabic,
                    child: Text(context.tr('arabic')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _confirmLogout,
                icon: const Icon(Icons.logout_rounded),
                label: Text(context.tr('logOut')),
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

class _GuestAccountPanel extends StatelessWidget {
  const _GuestAccountPanel({
    required this.panelColor,
    required this.foreground,
  });

  final Color panelColor;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: panelColor,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        Container(
          width: 52,
          height: 52,
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(
            color: Color(0xFF354A95),
            shape: BoxShape.circle,
          ),
          child: Iconify(_profileIcon),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('guestMode'),
                style: TextStyle(
                  color: foreground,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                context.tr('guestDataOnDevice'),
                style: TextStyle(
                  color: foreground.withValues(alpha: 0.75),
                  fontSize: 12.5,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ProfilePlaceholder extends StatelessWidget {
  const _ProfilePlaceholder({
    this.photoUrl,
    required this.uploading,
    required this.onChangePhoto,
  });

  final String? photoUrl;
  final bool uploading;
  final VoidCallback onChangePhoto;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        width: 64,
        height: 64,
        padding: photoUrl == null ? const EdgeInsets.all(13) : EdgeInsets.zero,
        decoration: const BoxDecoration(
          color: Color(0xFF354A95),
          shape: BoxShape.circle,
        ),
        child: photoUrl == null
            ? Iconify(_profileIcon)
            : ClipOval(
                child: Image.network(
                  _absolutePhotoUrl(photoUrl!),
                  fit: BoxFit.cover,
                ),
              ),
      ),
      const SizedBox(height: 5),
      TextButton(
        onPressed: uploading ? null : onChangePhoto,
        child: Text(
          uploading ? context.tr('uploading') : context.tr('changePhoto'),
          style: const TextStyle(fontSize: 11, color: Color(0xFF27448F)),
        ),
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
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: foreground, fontSize: 16),
        ),
        const SizedBox(height: 4),
        Align(alignment: AlignmentDirectional.centerEnd, child: trailing),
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

String _absolutePhotoUrl(String photoUrl) =>
    photoUrl.startsWith('http') ? photoUrl : '${ApiConfig.baseUrl}$photoUrl';
