import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/services/supabase_service.dart';
import 'business_profile_screen.dart';
import 'measurement_templates_screen.dart';
import 'email_password_screen.dart';


class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _pink = Color(0xFFD4537E);
  static const _black = Color(0xFF1A1015);
  static const _cream = Color(0xFFFDF8F2);
  static const _pinkSoft = Color(0xFFF4C0D1);

  Future<void> _logout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text(
          'Log out?',
          style: TextStyle(fontFamily: 'PlayfairDisplay', fontSize: 18),
        ),
        content: const Text(
          'You will need to log in again to access your account.',
          style: TextStyle(fontFamily: 'DMSans', fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel',
                style: TextStyle(fontFamily: 'DMSans', color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out',
                style: TextStyle(fontFamily: 'DMSans', color: _pink)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await SupabaseService.instance.signOut();
      if (context.mounted) context.go('/welcome');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _black,
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  Text(
                    'Settings',
                    style: TextStyle(
                      fontFamily: 'PlayfairDisplay',
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      fontStyle: FontStyle.italic,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  color: _cream,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(28),
                    topRight: Radius.circular(28),
                  ),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SettingsSection(
                        title: 'Business',
                        children: [
                          _SettingsRow(
                            icon: Icons.storefront_outlined,
                            label: 'Business Profile',
                            subtitle: 'Name, logo, location',
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                  const BusinessProfileScreen(),
                                ),
                              );
                            },
                          ),
                          _SettingsRow(
                            icon: Icons.straighten_outlined,
                            label: 'Measurement Templates',
                            subtitle: 'Genders served, manage templates',
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                  const MeasurementTemplatesScreen(),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      _SettingsSection(
                        title: 'Account',
                        children: [
                          _SettingsRow(
                            icon: Icons.mail_outline_rounded,
                            label: 'Email & Password',
                            subtitle: 'Manage login details',
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                  const EmailPasswordScreen(),
                                ),
                              );
                            },
                          ),
                          _SettingsRow(
                            icon: Icons.logout_rounded,
                            label: 'Log Out',
                            subtitle: null,
                            color: const Color(0xFFE85454),
                            onTap: () => _logout(context),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      _SettingsSection(
                        title: 'Support',
                        children: [
                          _SettingsRow(
                            icon: Icons.diversity_3_outlined,
                            label: 'Genders Served',
                            subtitle: 'Which clients you make clothes for',
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                  const MeasurementTemplatesScreen(),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SettingsSection({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: const TextStyle(
              fontFamily: 'DMSans',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF9A7F8A),
              letterSpacing: 0.5,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF4C0D1)),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final Color? color;
  final VoidCallback onTap;

  const _SettingsRow({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final rowColor = color ?? const Color(0xFF1A1015);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: (color ?? const Color(0xFFD4537E)).withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color ?? const Color(0xFFD4537E), size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'DMSans',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: rowColor,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        fontFamily: 'DMSans',
                        fontSize: 11,
                        color: Color(0xFF9A7F8A),
                      ),
                    ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: color ?? const Color(0xFF9A7F8A), size: 18),
          ],
        ),
      ),
    );
  }
}