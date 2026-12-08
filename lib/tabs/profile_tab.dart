
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:smart_spent_new/pages/profile/personal_info_page.dart';
import 'package:smart_spent_new/pages/profile/appearance_page.dart';

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  static const Color green = Color(0xFF08794F);
  static const Color darkGreen = Color(0xFF065F46);
  static const Color lightGreen = Color(0xFFE5F5EC);
  static const Color background = Color(0xFFF5FAF7);

  void showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void openPersonalInfo(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const PersonalInfoPage(),
      ),
    );
  }

  void openAppearance(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AppearancePage(),
      ),
    );
  }

  Future<void> logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();

    if (!context.mounted) return;

    Navigator.of(context).pushNamedAndRemoveUntil(
      '/login',
      (route) => false,
    );
  }

  Widget menuItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 16,
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: lightGreen,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(
                icon,
                color: green,
                size: 24,
              ),
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF17231D),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF78857D),
                    ),
                  ),
                ],
              ),
            ),

            const Icon(
              Icons.chevron_right,
              color: Color(0xFF78857D),
              size: 25,
            ),
          ],
        ),
      ),
    );
  }

  Widget menuSection({
    required BuildContext context,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFE5EEE8),
        ),
      ),
      child: Column(
        children: children,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    final displayName = user?.displayName ?? 'SmartSpent User';
    final email = user?.email ?? '';

    return Scaffold(
      backgroundColor: background,

      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: darkGreen,
        elevation: 0,

        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Menu'),
              ),
            );
          },
        ),

        title: Row(
          children: [
            const Text(
              'S',
              style: TextStyle(
                color: green,
                fontSize: 28,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'SmartSpent',
              style: TextStyle(
                color: darkGreen,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const Spacer(),
            const Text(
              'My Profile',
              style: TextStyle(
                color: Color(0xFF17231D),
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ],
        ),

        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none),
            onPressed: () {
              showMessage(context, 'Notifications coming soon');
            },
          ),
          const SizedBox(width: 8),
        ],
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Profile Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF08794F),
                      Color(0xFF065F46),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: green.withOpacity(0.15),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        CircleAvatar(
                          radius: 55,
                          backgroundColor: Colors.white,
                          backgroundImage: user?.photoURL != null
                              ? NetworkImage(user!.photoURL!)
                              : null,
                          child: user?.photoURL == null
                              ? const Icon(
                                  Icons.person,
                                  size: 65,
                                  color: green,
                                )
                              : null,
                        ),

                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: green,
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.camera_alt,
                            color: green,
                            size: 18,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    Text(
                      displayName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      email,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              const Text(
                'Account',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: darkGreen,
                ),
              ),

              const SizedBox(height: 14),

              menuSection(
                context: context,
                children: [
                  menuItem(
                    context: context,
                    icon: Icons.person_outline,
                    title: 'Personal Information',
                    subtitle: 'View your account details',
                    onTap: () => openPersonalInfo(context),
                  ),

                  const Divider(
                    height: 1,
                    indent: 75,
                    endIndent: 15,
                    color: Color(0xFFE8F0EA),
                  ),

                  menuItem(
                    context: context,
                    icon: Icons.lock_outline,
                    title: 'Change Password',
                    subtitle: 'Reset your account password',
                    onTap: () {
                      showMessage(
                        context,
                        'Change Password page coming soon',
                      );
                    },
                  ),
                ],
              ),

              const SizedBox(height: 28),

              const Text(
                'Preferences',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: darkGreen,
                ),
              ),

              const SizedBox(height: 14),

              menuSection(
                context: context,
                children: [
                  menuItem(
                    context: context,
                    icon: Icons.notifications_outlined,
                    title: 'Notifications',
                    subtitle: 'Manage notification preferences',
                    onTap: () {
                      showMessage(
                        context,
                        'Notifications page coming soon',
                      );
                    },
                  ),

                  const Divider(
                    height: 1,
                    indent: 75,
                    endIndent: 15,
                    color: Color(0xFFE8F0EA),
                  ),

                  menuItem(
                    context: context,
                    icon: Icons.palette_outlined,
                    title: 'Appearance',
                    subtitle: 'Customize your app experience',
                    onTap: () => openAppearance(context),
                  ),

                  const Divider(
                    height: 1,
                    indent: 75,
                    endIndent: 15,
                    color: Color(0xFFE8F0EA),
                  ),

                  menuItem(
                    context: context,
                    icon: Icons.shield_outlined,
                    title: 'Privacy & Security',
                    subtitle: 'Manage privacy and security',
                    onTap: () {
                      showMessage(
                        context,
                        'Privacy & Security page coming soon',
                      );
                    },
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // Logout
              Center(
                child: TextButton.icon(
                  onPressed: () => logout(context),
                  icon: const Icon(
                    Icons.logout,
                    color: Colors.red,
                  ),
                  label: const Text(
                    'Logout',
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              const Center(
                child: Text(
                  'SmartSpent • Manage your money smartly',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF94A39A),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
