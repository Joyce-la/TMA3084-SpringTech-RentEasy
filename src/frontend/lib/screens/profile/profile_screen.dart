import 'package:material_ui/material_ui.dart';

import 'package:src/screens/staff/staff_management_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$feature is coming soon.')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7F9),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back),
                      ),
                      Text(
                        'Profile',
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  Row(
                    children: [
                      const CircleAvatar(
                        radius: 32,
                        backgroundColor: Color(0xFFE5E5E5),
                        child: Icon(
                          Icons.person,
                          size: 36,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Staff User',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'staff@gmail.com',
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),

                  Expanded(
                    child: ListView(
                      children: [
                        _ProfileOption(
                          title: 'Account Information',
                          onTap: () =>
                              _showComingSoon(context, 'Account Information'),
                        ),
                        _ProfileOption(
                          title: 'Change Password',
                          onTap: () =>
                              _showComingSoon(context, 'Change Password'),
                        ),
                        _ProfileOption(
                          title: 'Notification Settings',
                          onTap: () =>
                              _showComingSoon(context, 'Notification Settings'),
                        ),
                        _ProfileOption(
                          title: 'Language',
                          trailing: 'English',
                          onTap: () => _showComingSoon(context, 'Language'),
                        ),
                        _ProfileOption(
                          title: 'Manage Staff Permissions',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const StaffManagementScreen(),
                              ),
                            );
                          },
                        ),
                        _ProfileOption(
                          title: 'Logout',
                          onTap: () => _showComingSoon(context, 'Logout'),
                        ),
                      ],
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
}

class _ProfileOption extends StatelessWidget {
  const _ProfileOption({
    required this.title,
    required this.onTap,
    this.trailing,
  });

  final String title;
  final String? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      title: Text(title, style: const TextStyle(fontSize: 16)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailing != null) ...[Text(trailing!), const SizedBox(width: 8)],
          const Icon(Icons.chevron_right),
        ],
      ),
      onTap: onTap,
    );
  }
}
