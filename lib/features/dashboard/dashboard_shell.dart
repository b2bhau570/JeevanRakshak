import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/app_models.dart';
import '../../core/widgets/common_widgets.dart';
import '../auth/auth_controller.dart';
import '../chat/chat_home_page.dart';
import '../profile/profile_page.dart';
import '../settings/settings_page.dart';
import '../admin/admin_dashboard_page.dart';
import '../doctor/doctor_dashboard_page.dart';
import '../patient/patient_dashboard_page.dart';

class DashboardShell extends StatefulWidget {
  const DashboardShell({
    super.key,
    required this.user,
  });

  final AppUser user;

  @override
  State<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends State<DashboardShell> {
  int _currentIndex = 0;

  String get _currentTitle {
    switch (_currentIndex) {
      case 0:
        return '${widget.user.role.label} Dashboard';
      case 1:
        return 'Chat';
      case 2:
        return 'Settings';
      case 3:
        return 'Profile';
      default:
        return 'JeevanRakshak';
    }
  }

  List<String> get _breadcrumbs {
    return <String>[
      'Home',
      _currentTitle,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = <Widget>[
      switch (widget.user.role) {
        UserRole.admin => AdminDashboardPage(user: widget.user),
        UserRole.doctor => DoctorDashboardPage(user: widget.user),
        UserRole.patient => PatientDashboardPage(user: widget.user),
      },
      ChatHomePage(user: widget.user),
      SettingsPage(user: widget.user),
      ProfilePage(user: widget.user),
    ];

    return Scaffold(
      drawer: _DashboardDrawer(
        user: widget.user,
        currentIndex: _currentIndex,
        onSelected: (int index) {
          setState(() => _currentIndex = index);
          Navigator.of(context).pop();
        },
      ),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(92),
        child: SafeArea(
          bottom: false,
          child: Builder(
            builder: (BuildContext context) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.35),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Welcome, ${widget.user.firstName}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _currentTitle,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Text(
                              'JeevanRakshak',
                              style: Theme.of(context).textTheme.titleLarge,
                              textAlign: TextAlign.center,
                            ),
                            Text(
                              widget.user.role.label,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: IconButton(
                            onPressed: () => Scaffold.of(context).openDrawer(),
                            icon: const Icon(Icons.menu_rounded),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (int index) => setState(() => _currentIndex = index),
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.chat_bubble_outline_rounded), label: 'Chat'),
          BottomNavigationBarItem(icon: Icon(Icons.settings_outlined), label: 'Settings'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline_rounded), label: 'Profile'),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              AppBreadcrumbs(items: _breadcrumbs),
              const SizedBox(height: 14),
              Expanded(
                child: IndexedStack(
                  index: _currentIndex,
                  children: pages,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardDrawer extends StatelessWidget {
  const _DashboardDrawer({
    required this.user,
    required this.currentIndex,
    required this.onSelected,
  });

  final AppUser user;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthController>();
    return Drawer(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: <Widget>[
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: UserBadge(name: user.fullName),
                title: Text(user.fullName),
                subtitle: Text('${user.role.label} • ${user.email}'),
              ),
              const SizedBox(height: 16),
              _DrawerTile(
                icon: Icons.home_rounded,
                label: 'Home',
                selected: currentIndex == 0,
                onTap: () => onSelected(0),
              ),
              _DrawerTile(
                icon: Icons.chat_bubble_outline_rounded,
                label: 'Chat',
                selected: currentIndex == 1,
                onTap: () => onSelected(1),
              ),
              _DrawerTile(
                icon: Icons.settings_outlined,
                label: 'Settings',
                selected: currentIndex == 2,
                onTap: () => onSelected(2),
              ),
              _DrawerTile(
                icon: Icons.person_outline_rounded,
                label: 'Profile',
                selected: currentIndex == 3,
                onTap: () => onSelected(3),
              ),
              const Spacer(),
              FilledButton.tonalIcon(
                onPressed: () => auth.signOut(),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Logout'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DrawerTile extends StatelessWidget {
  const _DrawerTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      selected: selected,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onTap: onTap,
    );
  }
}
