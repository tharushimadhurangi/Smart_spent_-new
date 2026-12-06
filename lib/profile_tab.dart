import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'providers/transaction_provider.dart';
import 'theme/app_theme.dart';

class ProfileTab extends StatelessWidget {
  final bool showHeader;
  final VoidCallback? onLogout;

  const ProfileTab({
    super.key,
    this.showHeader = true,
    this.onLogout,
  });

  static const Color green = Color(0xFF087A3D);
  static const Color darkGreen = Color(0xFF075D32);
  static const Color lightGreen = Color(0xFFE2F7E9);
  static const Color background = Color(0xFFF5FBF7);
  static const Color textColor = Color(0xFF17251C);
  static const Color mutedColor = Color(0xFF718477);

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransactionProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? theme.scaffoldBackgroundColor : background,
      body: SafeArea(
        top: showHeader,
        child: SingleChildScrollView(
          child: Column(
            children: [
              if (showHeader) _buildHeader(context),
              _buildProfileInfo(provider),
              _buildProfileMenu(context),
              _buildLogoutButton(context),
              const SizedBox(height: 25),
              Text(
                'SmartSpend • Manage your money smartly',
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: mutedColor,
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // Header
  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 5),
      child: Row(
        children: [
          _headerButton(
            icon: Icons.arrow_back_rounded,
            onTap: () {
              Navigator.maybePop(context);
            },
          ),
          Expanded(
            child: Text(
              'My Profile',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 27,
                fontWeight: FontWeight.w900,
                color: darkGreen,
              ),
            ),
          ),
          _headerButton(
            icon: Icons.settings_outlined,
            onTap: () {
              _showMessage(context, 'Settings selected');
            },
          ),
        ],
      ),
    );
  }

  Widget _headerButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 42,
        width: 42,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(
          icon,
          color: darkGreen,
          size: 25,
        ),
      ),
    );
  }

  // Profile information connected to actual logged-in Firebase user
  Widget _buildProfileInfo(TransactionProvider provider) {
    final userName = provider.currentUserName;
    final userEmail = provider.currentUserEmail ?? 'Not signed in with email';
    final photoUrl = provider.currentUserPhotoUrl;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 25),
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                height: 118,
                width: 118,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFD5F5E0),
                  border: Border.all(
                    color: Colors.white,
                    width: 4,
                  ),
                  image: (photoUrl != null && photoUrl.isNotEmpty)
                      ? DecorationImage(
                          image: NetworkImage(photoUrl),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: (photoUrl == null || photoUrl.isEmpty)
                    ? const Icon(
                        Icons.person_rounded,
                        size: 78,
                        color: green,
                      )
                    : null,
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  height: 37,
                  width: 37,
                  decoration: BoxDecoration(
                    color: green,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: 3,
                    ),
                  ),
                  child: const Icon(
                    Icons.camera_alt_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Text(
            userName,
            style: GoogleFonts.nunito(
              fontSize: 25,
              fontWeight: FontWeight.w900,
              color: textColor,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.email_outlined,
                size: 19,
                color: green,
              ),
              const SizedBox(width: 7),
              Text(
                userEmail,
                style: GoogleFonts.nunito(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: mutedColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 22,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFD8F6E1),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.check_circle,
                  color: green,
                  size: 21,
                ),
                const SizedBox(width: 9),
                Text(
                  'Active Member',
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: darkGreen,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Profile menu
  Widget _buildProfileMenu(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 18),
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: green.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        children: [
          _menuItem(
            context,
            icon: Icons.person_outline_rounded,
            title: 'Personal Information',
            subtitle: 'Update your personal details',
            onTap: () {
              _showMessage(context, 'Personal Information');
            },
          ),
          _menuDivider(),
          _menuItem(
            context,
            icon: Icons.lock_outline_rounded,
            title: 'Change Password',
            subtitle: 'Keep your account secure',
            onTap: () {
              _showMessage(context, 'Change Password');
            },
          ),
          _menuDivider(),
          _menuItem(
            context,
            icon: Icons.notifications_none_rounded,
            title: 'Notifications',
            subtitle: 'Manage your alerts and reminders',
            onTap: () {
              _showMessage(context, 'Notifications');
            },
          ),
          _menuDivider(),
          _menuItem(
            context,
            icon: Icons.palette_outlined,
            title: 'Appearance',
            subtitle: 'Switch between Light & Dark theme',
            onTap: () {
              AppTheme.toggleTheme();
            },
          ),
          _menuDivider(),
          _menuItem(
            context,
            icon: Icons.shield_outlined,
            title: 'Privacy & Security',
            subtitle: 'Control your data and privacy',
            onTap: () {
              _showMessage(context, 'Privacy & Security');
            },
          ),
        ],
      ),
    );
  }

  // Menu item
  Widget _menuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            Container(
              height: 58,
              width: 58,
              decoration: BoxDecoration(
                color: lightGreen,
                borderRadius: BorderRadius.circular(17),
              ),
              child: Icon(
                icon,
                color: green,
                size: 29,
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.nunito(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: mutedColor,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 27,
              color: Color(0xFF68756D),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuDivider() {
    return const Divider(
      height: 1,
      thickness: 1,
      color: Color(0xFFE8F0EA),
    );
  }

  // Logout button
  Widget _buildLogoutButton(BuildContext context) {
    return GestureDetector(
      onTap: () {
        _showLogoutDialog(context);
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(18, 22, 18, 0),
        padding: const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 19,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF3F2),
          borderRadius: BorderRadius.circular(23),
          border: Border.all(
            color: const Color(0xFFF4CECA),
          ),
        ),
        child: Row(
          children: [
            Container(
              height: 53,
              width: 53,
              decoration: BoxDecoration(
                color: const Color(0xFFFFE7E5),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.logout_rounded,
                color: Color(0xFFD52E2E),
                size: 27,
              ),
            ),
            const SizedBox(width: 17),
            Text(
              'Log Out',
              style: GoogleFonts.nunito(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                color: const Color(0xFFD52E2E),
              ),
            ),
            const Spacer(),
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFFD52E2E),
              size: 30,
            ),
          ],
        ),
      ),
    );
  }

  // Logout confirmation
  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Text(
            'Log Out?',
            style: GoogleFonts.nunito(
              fontWeight: FontWeight.w900,
              color: textColor,
            ),
          ),
          content: Text(
            'Are you sure you want to log out of your account?',
            style: GoogleFonts.nunito(
              fontWeight: FontWeight.w600,
              color: mutedColor,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text(
                'Cancel',
                style: TextStyle(color: green),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                if (onLogout != null) {
                  onLogout!();
                  return;
                }
                if (Firebase.apps.isNotEmpty) {
                  await FirebaseAuth.instance.signOut();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD52E2E),
                foregroundColor: Colors.white,
              ),
              child: const Text('Log Out'),
            ),
          ],
        );
      },
    );
  }

  // Message helper
  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: darkGreen,
      ),
    );
  }
}
