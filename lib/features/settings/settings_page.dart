import 'package:google_fonts/google_fonts.dart';
import 'package:iconify_flutter/iconify_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../shared/timss_header.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.themeMode,
    required this.notificationsEnabled,
    required this.showCountdown,
    required this.onThemeModeChanged,
    required this.onNotificationsChanged,
    required this.onShowCountdownChanged,
  });

  final ThemeMode themeMode;
  final bool notificationsEnabled;
  final bool showCountdown;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<bool> onNotificationsChanged;
  final ValueChanged<bool> onShowCountdownChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final foreground = isDark ? Colors.white : Colors.black;
    final panelColor = isDark ? const Color(0xFF292E40) : const Color(0xFFD9D9D9);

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
            _ProfileField(label: 'Name', hint: 'Available after profile setup', panelColor: panelColor, foreground: foreground),
            const SizedBox(height: 7),
            _ProfileField(label: 'School', hint: 'Available after profile setup', panelColor: panelColor, foreground: foreground),
            const SizedBox(height: 7),
            _ProfileField(label: 'Section', hint: 'Available after profile setup', panelColor: panelColor, foreground: foreground),
            const SizedBox(height: 10),
            Center(
              child: Tooltip(
                message: 'Profile saving will be enabled when the student database is connected.',
                child: FilledButton(
                  onPressed: null,
                  style: FilledButton.styleFrom(
                    disabledBackgroundColor: const Color(0xFF27448F).withOpacity(0.55),
                    disabledForegroundColor: Colors.white,
                  ),
                  child: const Text('Save changes'),
                ),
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
                    value: themeMode == ThemeMode.dark,
                    activeColor: Colors.white,
                    activeTrackColor: const Color(0xFF1E2A6D),
                    onChanged: (isDark) => onThemeModeChanged(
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
                value: showCountdown,
                activeColor: Colors.white,
                activeTrackColor: const Color(0xFF1E2A6D),
                onChanged: onShowCountdownChanged,
              ),
            ),
            const SizedBox(height: 16),
            _SettingsRow(
              label: 'Get Notifications:',
              panelColor: panelColor,
              foreground: foreground,
              trailing: Switch(
                value: notificationsEnabled,
                activeColor: Colors.white,
                activeTrackColor: const Color(0xFF1E2A6D),
                onChanged: onNotificationsChanged,
              ),
            ),
            const SizedBox(height: 16),
            _SettingsRow(
              label: 'Language:',
              panelColor: panelColor,
              foreground: foreground,
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF172260),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Text(
                  'English',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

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
        decoration: const BoxDecoration(color: Color(0xFF354A95), shape: BoxShape.circle),
        child: Iconify(_profileIcon),
      ),
      const SizedBox(height: 5),
      const Text('Profile photo available after setup', style: TextStyle(fontSize: 11, color: Color(0xFF27448F))),
    ],
  );
}

class _ProfileField extends StatelessWidget {
  const _ProfileField({required this.label, required this.hint, required this.panelColor, required this.foreground});
  final String label;
  final String hint;
  final Color panelColor;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    decoration: BoxDecoration(color: panelColor, borderRadius: BorderRadius.circular(10)),
    child: Row(
      children: [
        Text(label, style: TextStyle(color: foreground, fontWeight: FontWeight.w600)),
        const Spacer(),
        Text(hint, style: const TextStyle(color: Color(0xFF6D7280), fontSize: 10)),
      ],
    ),
  );
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({required this.label, required this.panelColor, required this.foreground, required this.trailing});
  final String label;
  final Color panelColor;
  final Color foreground;
  final Widget trailing;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(color: panelColor, borderRadius: BorderRadius.circular(12)),
    child: Row(
      children: [
        Expanded(child: Text(label, style: TextStyle(color: foreground, fontSize: 16))),
        trailing,
      ],
    ),
  );
}

const _profileIcon = '<svg viewBox="0 0 24 24" fill="#FFFFFF"><circle cx="12" cy="8" r="4"/><path d="M4 21c0-4.4 3.6-7 8-7s8 2.6 8 7z"/></svg>';
const _sunIcon = '<svg viewBox="0 0 24 24" fill="none" stroke="#6B7280" stroke-width="1.8"><circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/></svg>';
const _moonIcon = '<svg viewBox="0 0 24 24" fill="none" stroke="#6B7280" stroke-width="1.8"><path d="M21 14.5A9 9 0 0 1 9.5 3 9 9 0 1 0 21 14.5z"/></svg>';
