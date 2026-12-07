import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../pages/profile/personal_info_page.dart';
import 'package:smart_spent_new/pages/profile/appearance_page.dart';

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  static const Color green = Color(0xFF087A3D);
  static const Color darkGreen = Color(0xFF075D32);
  static const Color mint = Color(0xFFEAF7EE);
  static const Color lightMint = Color(0xFFF5FBF6);
  static const Color textColor = Color(0xFF17251C);
  static const Color mutedColor = Color(0xFF718477);

  User? get currentUser => FirebaseAuth.instance.currentUser;

  String get userName {
    final user = currentUser;

    if (user == null) return 'SmartSpend User';

    if (user.displayName != null &&
        user.displayName!.trim().isNotEmpty) {
      return user.displayName!;
    }

    if (user.email != null && user.email!.contains('@')) {
      return user.email!.split('@').first;
    }

    return 'SmartSpend User';
  }

  String get userEmail {
    return currentUser?.email ?? 'No email available';
  }

  String get userInitials {
    final name = userName.trim();

    if (name.isEmpty) return 'S';

    final parts = name.split(' ');

    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }

    return name[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: lightMint,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildProfileCard(),

              const SizedBox(height: 25),

              _buildSectionTitle('Account'),

              const SizedBox(height: 12),

              _buildMenuCard(
                context,
                items: [
                  _ProfileMenuItem(
                    icon: Icons.person_outline_rounded,
                    title: 'Personal Information',
                    subtitle: 'View your account details',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const PersonalInfoPage(),
                        ),
                      );
                    },
                  ),
                  _ProfileMenuItem(
                    icon: Icons.lock_outline_rounded,
                    title: 'Change Password',
                    subtitle: 'Reset your account password',
                    onTap: () => _resetPassword(context),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              _buildSectionTitle('Preferences'),

              const SizedBox(height: 12),

              _buildMenuCard(
                context,
                items: [
                  _ProfileMenuItem(
                    icon: Icons.notifications_none_rounded,
                    title: 'Notifications',
                    subtitle: 'Manage notification preferences',
                    onTap: () => _showComingSoon(
                      context,
                      'Notifications',
                    ),
                  ),
                  _ProfileMenuItem(
                    icon: Icons.palette_outlined,
                    title: 'Appearance',
                    subtitle: 'Customize your app experience',
                    onTap: () => _showComingSoon(
                      context,
                      'Appearance',
                    ),
                  ),
                  _ProfileMenuItem(
                    icon: Icons.shield_outlined,
                    title: 'Privacy & Security',
                    subtitle: 'Manage privacy and security',
                    onTap: () => _showComingSoon(
                      context,
                      'Privacy & Security',
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 25),

              _buildLogoutButton(context),

              const SizedBox(height: 25),

              Center(
                child: Column(
                  children: [
                    Text(
                      'SmartSpend',
                      style: GoogleFonts.nunito(
                        color: green,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Manage your money smartly',
                      style: GoogleFonts.nunito(
                        color: mutedColor,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Version 1.0.0',
                      style: GoogleFonts.nunito(
                        color: mutedColor,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // PROFILE CARD WITH PHOTO, NAME AND EMAIL
  Widget _buildProfileCard() {
    return Container(
      width: double.infinity,
      height: 250,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [green, darkGreen],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: green.withValues(alpha: 0.15),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const _EditableProfileAvatar(),

            const SizedBox(height: 12),

            Text(
              userName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),

            const SizedBox(height: 5),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Text(
                userEmail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // SECTION TITLE
  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.nunito(
        color: textColor,
        fontSize: 18,
        fontWeight: FontWeight.w900,
      ),
    );
  }

  // MENU CARD
  Widget _buildMenuCard(
    BuildContext context, {
    required List<_ProfileMenuItem> items,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFE3EDE5),
        ),
      ),
      child: Column(
        children: List.generate(items.length, (index) {
          final item = items[index];

          return Column(
            children: [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: Container(
                  width: 45,
                  height: 45,
                  decoration: BoxDecoration(
                    color: mint,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    item.icon,
                    color: green,
                    size: 23,
                  ),
                ),
                title: Text(
                  item.title,
                  style: GoogleFonts.nunito(
                    color: textColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                subtitle: Text(
                  item.subtitle,
                  style: GoogleFonts.nunito(
                    color: mutedColor,
                    fontSize: 11,
                  ),
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: mutedColor,
                ),
                onTap: item.onTap,
              ),

              if (index != items.length - 1)
                const Divider(
                  height: 1,
                  indent: 75,
                  endIndent: 16,
                  color: Color(0xFFEAF0EB),
                ),
            ],
          );
        }),
      ),
    );
  }

  // PERSONAL INFORMATION
  void _showPersonalInfo(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(25),
        ),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Personal Information',
                style: GoogleFonts.nunito(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: textColor,
                ),
              ),

              const SizedBox(height: 20),

              _infoRow('Name', userName),

              const SizedBox(height: 15),

              _infoRow('Email', userEmail),

              const SizedBox(height: 15),

              _infoRow(
                'Account',
                currentUser == null ? 'Signed out' : 'Active',
              ),

              const SizedBox(height: 25),
            ],
          ),
        );
      },
    );
  }

  Widget _infoRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.nunito(
            color: mutedColor,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 4),

        Text(
          value,
          style: GoogleFonts.nunito(
            color: textColor,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  // RESET PASSWORD
  Future<void> _resetPassword(BuildContext context) async {
    final email = currentUser?.email;

    if (email == null || email.isEmpty) {
      _showMessage(context, 'No email address found.');
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: email,
      );

      if (!context.mounted) return;

      _showMessage(
        context,
        'Password reset email sent to $email',
      );
    } on FirebaseAuthException catch (e) {
      if (!context.mounted) return;

      _showMessage(
        context,
        e.message ?? 'Unable to send reset email.',
      );
    } catch (_) {
      if (!context.mounted) return;

      _showMessage(
        context,
        'Something went wrong. Please try again.',
      );
    }
  }

  // COMING SOON
  void _showComingSoon(
    BuildContext context,
    String feature,
  ) {
    _showMessage(
      context,
      '$feature settings coming soon',
    );
  }

  // SNACKBAR
  void _showMessage(
    BuildContext context,
    String message,
  ) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  // LOGOUT BUTTON
  Widget _buildLogoutButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: OutlinedButton.icon(
        onPressed: () => _confirmLogout(context),
        icon: const Icon(
          Icons.logout_rounded,
          color: Color(0xFFE53935),
        ),
        label: Text(
          'Logout',
          style: GoogleFonts.nunito(
            color: const Color(0xFFE53935),
            fontSize: 15,
            fontWeight: FontWeight.w900,
          ),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          side: const BorderSide(
            color: Color(0xFFFFDADA),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  // LOGOUT CONFIRMATION
  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Text(
            'Logout?',
            style: GoogleFonts.nunito(
              color: textColor,
              fontWeight: FontWeight.w900,
            ),
          ),
          content: Text(
            'Are you sure you want to logout from SmartSpend?',
            style: GoogleFonts.nunito(
              color: mutedColor,
              fontSize: 14,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: Text(
                'Cancel',
                style: GoogleFonts.nunito(
                  color: mutedColor,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dialogContext);

                try {
                  await FirebaseAuth.instance.signOut();
                } catch (e) {
                  if (!context.mounted) return;

                  _showMessage(
                    context,
                    'Logout failed. Please try again.',
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: green,
                foregroundColor: Colors.white,
              ),
              child: Text(
                'Logout',
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// CIRCLE PROFILE PHOTO - GALLERY PICKER
class _EditableProfileAvatar extends StatefulWidget {
  const _EditableProfileAvatar();

  @override
  State<_EditableProfileAvatar> createState() =>
      _EditableProfileAvatarState();
}

class _EditableProfileAvatarState
    extends State<_EditableProfileAvatar> {
  XFile? _profileImage;

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();

      final image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (image != null && mounted) {
        setState(() {
          _profileImage = image;
        });
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to select profile photo.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _pickImage,
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.7),
                width: 4,
              ),
              image: _profileImage != null
                  ? DecorationImage(
                      image: FileImage(
                        File(_profileImage!.path),
                      ),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: _profileImage == null
                ? const Icon(
                    Icons.person_rounded,
                    color: Color(0xFF087A3D),
                    size: 60,
                  )
                : null,
          ),

          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Color(0xFF087A3D),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.camera_alt_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}

// PROFILE MENU MODEL
class _ProfileMenuItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ProfileMenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
}