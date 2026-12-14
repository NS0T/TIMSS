import 'package:iconify_flutter/iconify_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_config.dart';
import '../../core/localization/app_locale.dart';
import '../auth/student_profile.dart';
import '../dashboard/student_dashboard_page.dart';
import '../exam/exam_page.dart'
    show ApiExamRepository, ExamRepository, GuestExamRepository;
import '../history/exam_history_page.dart';
import '../home/home_page.dart';
import '../settings/settings_page.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.studentProfile,
    required this.onProfileUpdated,
    required this.onLogout,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.notificationsEnabled,
    required this.onNotificationsEnabledChanged,
    this.isGuest = false,
  });

  final StudentProfile studentProfile;
  final ValueChanged<StudentProfile> onProfileUpdated;
  final VoidCallback onLogout;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  /// Persisted at app level (Settings toggle) so the daily reminder
  /// survives restarts; changes are handled by the owner, which also
  /// schedules/cancels the reminder.
  final bool notificationsEnabled;
  final ValueChanged<bool> onNotificationsEnabledChanged;
  final bool isGuest;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;
  bool _showCountdown = true;
  int _resultsRevision = 0;

  /// Bumped after a successful exam submission so the dashboard and history
  /// pages re-fetch their data instead of showing the scores cached since the
  /// app was opened.
  void _refreshResults() => setState(() => _resultsRevision++);

  void _goHome() {
    setState(() => _selectedIndex = 0);
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _goToDashboard() {
    setState(() => _selectedIndex = 1);
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final ExamRepository examRepository = widget.isGuest
        ? const GuestExamRepository()
        : const ApiExamRepository();
    final pages = [
      HomePage(
        onExamSubmitted: _refreshResults,
        repository: examRepository,
        isGuest: widget.isGuest,
        showCountdown: _showCountdown,
        revision: _resultsRevision,
        onGoHome: _goHome,
        onGoToDashboard: _goToDashboard,
      ),
      StudentDashboardPage(
        revision: _resultsRevision,
        isGuest: widget.isGuest,
        guestName: widget.isGuest ? widget.studentProfile.fullName : null,
      ),
      ExamHistoryPage(revision: _resultsRevision, isGuest: widget.isGuest),
      SettingsPage(
        studentProfile: widget.studentProfile,
        isGuest: widget.isGuest,
        onProfileUpdated: widget.onProfileUpdated,
        onLogout: widget.onLogout,
        themeMode: widget.themeMode,
        notificationsEnabled: widget.notificationsEnabled,
        showCountdown: _showCountdown,
        onThemeModeChanged: widget.onThemeModeChanged,
        onNotificationsChanged: widget.onNotificationsEnabledChanged,
        onShowCountdownChanged: (enabled) {
          setState(() => _showCountdown = enabled);
        },
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: _StudentNavigationBar(
        firstName: widget.studentProfile.fullName
            .trim()
            .split(RegExp(r'\s+'))
            .first,
        photoUrl: widget.isGuest ? null : widget.studentProfile.photoUrl,
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
      ),
    );
  }
}

class _StudentNavigationBar extends StatelessWidget {
  const _StudentNavigationBar({
    required this.firstName,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.photoUrl,
  });

  final String firstName;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.fromLTRB(8, 8, 8, 12),
    child: Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF293153),
        borderRadius: BorderRadius.circular(32),
      ),
      child: Row(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(vertical: 7),
            child: Row(
              children: [
                _Avatar(photoUrl: photoUrl),
                const SizedBox(width: 8),
                Text(
                  firstName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          _NavigationButton(
            label: context.tr('home'),
            icon: Icons.home,
            selected: selectedIndex == 0,
            onTap: () => onDestinationSelected(0),
          ),
          _NavigationButton(
            label: context.tr('dashboard'),
            icon: Icons.dashboard,
            selected: selectedIndex == 1,
            onTap: () => onDestinationSelected(1),
          ),
          _NavigationButton(
            label: context.tr('history'),
            icon: Icons.history,
            selected: selectedIndex == 2,
            onTap: () => onDestinationSelected(2),
          ),
          _NavigationButton(
            label: context.tr('settings'),
            icon: Icons.settings_sharp,
            selected: selectedIndex == 3,
            onTap: () => onDestinationSelected(3),
          ),
        ],
      ),
    ),
  );
}

class _Avatar extends StatelessWidget {
  const _Avatar({this.photoUrl});

  final String? photoUrl;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: 16,
    backgroundColor: const Color(0xFFD9D9D9),
    backgroundImage: photoUrl == null
        ? null
        : NetworkImage(_absolutePhotoUrl(photoUrl!)),
    child: photoUrl == null
        ? const SizedBox(width: 19, height: 19, child: Iconify(_personIcon))
        : null,
  );
}

String _absolutePhotoUrl(String photoUrl) =>
    photoUrl.startsWith('http') ? photoUrl : '${ApiConfig.baseUrl}$photoUrl';

class _NavigationButton extends StatelessWidget {
  const _NavigationButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: Material(
      color: selected
          ? Colors.white.withValues(alpha: 0.16)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, size: 23, color: Colors.white),
        ),
      ),
    ),
  );
}

const _personIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#293153" stroke-width="1.8"><circle cx="12" cy="8" r="3"/><path d="M5 21c.7-4 3-6 7-6s6.3 2 7 6"/></svg>';
