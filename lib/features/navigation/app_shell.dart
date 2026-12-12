import 'package:iconify_flutter/iconify_flutter.dart';
import 'package:flutter/material.dart';

import '../auth/student_profile.dart';
import '../dashboard/student_dashboard_page.dart';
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
  });

  final StudentProfile studentProfile;
  final ValueChanged<StudentProfile> onProfileUpdated;
  final VoidCallback onLogout;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;
  bool _notificationsEnabled = false;
  bool _showCountdown = false;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const HomePage(),
      const StudentDashboardPage(),
      const ExamHistoryPage(),
      SettingsPage(
        studentProfile: widget.studentProfile,
        onProfileUpdated: widget.onProfileUpdated,
        onLogout: widget.onLogout,
        themeMode: widget.themeMode,
        notificationsEnabled: _notificationsEnabled,
        showCountdown: _showCountdown,
        onThemeModeChanged: widget.onThemeModeChanged,
        onNotificationsChanged: (enabled) {
          setState(() => _notificationsEnabled = enabled);
        },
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
  });

  final String firstName;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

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
                const _Avatar(),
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
            label: 'Home',
            icon: _homeIcon,
            selected: selectedIndex == 0,
            onTap: () => onDestinationSelected(0),
          ),
          _NavigationButton(
            label: 'Dashboard',
            icon: _dashboardIcon,
            selected: selectedIndex == 1,
            onTap: () => onDestinationSelected(1),
          ),
          _NavigationButton(
            label: 'History',
            icon: _historyIcon,
            selected: selectedIndex == 2,
            onTap: () => onDestinationSelected(2),
          ),
          _NavigationButton(
            label: 'Settings',
            icon: _settingsIcon,
            selected: selectedIndex == 3,
            onTap: () => onDestinationSelected(3),
          ),
        ],
      ),
    ),
  );
}

class _Avatar extends StatelessWidget {
  const _Avatar();

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: 16,
    backgroundColor: const Color(0xFFD9D9D9),
    child: const SizedBox(width: 19, height: 19, child: Iconify(_personIcon)),
  );
}

class _NavigationButton extends StatelessWidget {
  const _NavigationButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: Material(
      color: selected ? Colors.white.withOpacity(0.16) : Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: SizedBox(width: 23, height: 23, child: Iconify(icon)),
        ),
      ),
    ),
  );
}

const _personIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#293153" stroke-width="1.8"><circle cx="12" cy="8" r="3"/><path d="M5 21c.7-4 3-6 7-6s6.3 2 7 6"/></svg>';
const _homeIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#FFFFFF" stroke-width="2"><path d="m3 11 9-8 9 8v9a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1z"/><path d="M9 21v-6h6v6"/></svg>';
const _dashboardIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#FFFFFF" stroke-width="2"><rect x="3" y="3" width="7" height="8" rx="1"/><rect x="14" y="3" width="7" height="12" rx="1"/><rect x="3" y="15" width="7" height="6" rx="1"/><rect x="14" y="19" width="7" height="2" rx="1"/></svg>';
const _historyIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#FFFFFF" stroke-width="2"><path d="M3 12a9 9 0 1 0 3-6.7"/><path d="M3 4v5h5M12 7v5l3 2"/></svg>';
const _settingsIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#FFFFFF" stroke-width="2"><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.7 1.7 0 0 0 .3 1.9l.1.1-2.1 2.1-.1-.1a1.7 1.7 0 0 0-1.9-.3 1.7 1.7 0 0 0-1 1.5v.2h-3v-.2a1.7 1.7 0 0 0-1-1.5 1.7 1.7 0 0 0-1.9.3l-.1.1-2.1-2.1.1-.1a1.7 1.7 0 0 0 .3-1.9 1.7 1.7 0 0 0 1.5-1H5.3v-3h.2a1.7 1.7 0 0 0 1.5-1 1.7 1.7 0 0 0-.3-1.9l-.1-.1 2.1-2.1.1.1a1.7 1.7 0 0 0 1.9.3 1.7 1.7 0 0 0 1-1.5v-.2h3v.2a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.9-.3l.1-.1 2.1 2.1-.1.1a1.7 1.7 0 0 0-.3 1.9 1.7 1.7 0 0 0 1.5 1h.2v3h-.2a1.7 1.7 0 0 0-1.4 1z"/></svg>';
