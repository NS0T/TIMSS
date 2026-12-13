import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_config.dart';
import '../../core/localization/app_locale.dart';
import '../auth/auth_repository.dart';
import '../auth/teacher_sign_in_page.dart';
import '../shared/timss_header.dart';
import 'teacher_repository.dart';

class TeacherAccountPage extends StatefulWidget {
  const TeacherAccountPage({
    super.key,
    required this.repository,
    required this.onProfileChanged,
  });

  final TeacherRepository repository;
  final ValueChanged<TeacherProfile> onProfileChanged;

  @override
  State<TeacherAccountPage> createState() => _TeacherAccountPageState();
}

class _TeacherAccountPageState extends State<TeacherAccountPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();
  late Future<TeacherProfile> _profileFuture;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _profileFuture = widget.repository.fetchProfile();
  }

  @override
  void dispose() {
    _email.dispose();
    _phone.dispose();
    _currentPassword.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  void _setProfile(TeacherProfile profile) {
    _email.text = profile.email;
    _phone.text = profile.phone;
  }

  Future<void> _pickPhoto() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      imageQuality: 85,
    );
    if (image == null) return;
    setState(() => _saving = true);
    try {
      await widget.repository.uploadPhoto(await image.readAsBytes());
      final profile = await widget.repository.fetchProfile();
      widget.onProfileChanged(profile);
      if (mounted) {
        setState(() {
          _profileFuture = Future.value(profile);
        });
      }
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final profile = await widget.repository.updateProfile(
        email: _email.text.trim(),
        phone: _phone.text.trim(),
        currentPassword: _currentPassword.text,
        newPassword: _newPassword.text,
        confirmPassword: _confirmPassword.text,
      );
      _currentPassword.clear();
      _newPassword.clear();
      _confirmPassword.clear();
      widget.onProfileChanged(profile);
      if (mounted) {
        setState(() {
          _profileFuture = Future.value(profile);
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Account changes saved.')));
      }
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const TimssHeader(),
    body: SafeArea(
      top: false,
      child: FutureBuilder<TeacherProfile>(
        future: _profileFuture,
        builder: (context, snapshot) {
          final locale = AppLocaleScope.of(context);
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Could not load the account settings.'),
                    const SizedBox(height: 8),
                    Text(
                      snapshot.error.toString().replaceFirst('Exception: ', ''),
                      textAlign: TextAlign.center,
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _profileFuture = widget.repository.fetchProfile();
                        });
                      },
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            );
          }
          final profile = snapshot.data!;
          if (_email.text.isEmpty && _phone.text.isEmpty) _setProfile(profile);
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.tr('settings'),
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 34,
                          backgroundColor: const Color(0xFF354A95),
                          backgroundImage: profile.photoUrl == null
                              ? null
                              : NetworkImage(
                                  _absolutePhotoUrl(profile.photoUrl!),
                                ),
                          child: profile.photoUrl == null
                              ? const Icon(
                                  Icons.person,
                                  color: Colors.white,
                                  size: 42,
                                )
                              : null,
                        ),
                        TextButton(
                          onPressed: _saving ? null : _pickPhoto,
                          child: Text(context.tr('changePhoto')),
                        ),
                      ],
                    ),
                  ),
                  _label(context.tr('name')),
                  TextFormField(
                    initialValue: profile.name,
                    enabled: false,
                    decoration: _decoration(
                      context.tr('teacherName'),
                      Icons.lock_outline,
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(top: 5, bottom: 12),
                    child: Text(
                      context.tr('teacherNameLocked'),
                      style: const TextStyle(
                        color: Color(0xFFB3261E),
                        fontSize: 11,
                      ),
                    ),
                  ),
                  _label(context.tr('phoneNumber')),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: _decoration(
                      '07X XXX XXXX',
                      Icons.phone_outlined,
                    ),
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? 'Phone number is required'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  _label(context.tr('email')),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: _decoration(
                      'teacher@email.com',
                      Icons.email_outlined,
                    ),
                    validator: (value) =>
                        RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                            .hasMatch((value ?? '').trim())
                        ? null
                        : 'Enter a valid email address',
                  ),
                  const SizedBox(height: 12),
                  _label(context.tr('currentPassword')),
                  TextFormField(
                    controller: _currentPassword,
                    obscureText: true,
                    decoration: _decoration('••••••••', Icons.lock_outline),
                  ),
                  const SizedBox(height: 12),
                  _label(context.tr('newPassword')),
                  TextFormField(
                    controller: _newPassword,
                    obscureText: true,
                    decoration: _decoration('••••••••', Icons.lock_outline),
                  ),
                  const SizedBox(height: 12),
                  _label(context.tr('confirmNewPassword')),
                  TextFormField(
                    controller: _confirmPassword,
                    obscureText: true,
                    decoration: _decoration('••••••••', Icons.lock_outline),
                    validator: (value) =>
                        _newPassword.text.isNotEmpty &&
                            value != _newPassword.text
                        ? 'New passwords do not match'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF102B85),
                    ),
                    child: Text(
                      _saving
                          ? context.tr('saving')
                          : context.tr('saveChanges'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _label(context.tr('language')),
                  DropdownButtonFormField<AppLanguage>(
                    initialValue: locale.language,
                    decoration: _decoration(
                      context.tr('selectLanguage'),
                      Icons.language,
                    ),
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
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: _saving
                        ? null
                        : () async {
                            await AuthRepository().logout();
                            if (!context.mounted) return;
                            Navigator.of(context).pushAndRemoveUntil(
                              MaterialPageRoute<void>(
                                builder: (_) => const TeacherSignInPage(),
                              ),
                              (_) => false,
                            );
                          },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB3261E),
                    ),
                    child: Text(context.tr('logOut')),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );

  Widget _label(String value) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      value,
      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
    ),
  );

  InputDecoration _decoration(String hint, IconData icon) => InputDecoration(
    hintText: hint,
    suffixIcon: Icon(icon, size: 18),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(9)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
  );
}

String _absolutePhotoUrl(String photoUrl) =>
    photoUrl.startsWith('http') ? photoUrl : '${ApiConfig.baseUrl}$photoUrl';
