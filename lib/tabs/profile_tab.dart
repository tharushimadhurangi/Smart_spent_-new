import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import '../screens/legal/legal_privacy_screen.dart';
import 'package:smart_spent_new/pages/profile/personal_info_page.dart';
import 'package:smart_spent_new/pages/profile/appearance_page.dart';
import 'package:smart_spent_new/pages/profile/change_password_page.dart';

// SmartSpent Colors
const Color smartGreen = Color(0xFF087A3D);
const Color smartDarkGreen = Color(0xFF065F46);
const Color smartLightGreen = Color(0xFFE5F5EC);
const Color smartBackground = Color(0xFFF3FAF6);

// SmartSpent Logo
class SmartSpentLogo extends StatelessWidget {
  final double size;

  const SmartSpentLogo({super.key, this.size = 45});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'S',
          style: GoogleFonts.lilitaOne(
            fontSize: size,
            height: 0.9,
            color: smartGreen,
          ),
        ),
        const SizedBox(width: 2),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'mart',
              style: GoogleFonts.lilitaOne(
                fontSize: size * 0.35,
                height: 0.95,
                color: smartGreen,
              ),
            ),
            Text(
              'pend',
              style: GoogleFonts.lilitaOne(
                fontSize: size * 0.35,
                height: 0.95,
                color: smartGreen,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// PROFILE TAB
class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  User? user;
  bool uploading = false;

  @override
  void initState() {
    super.initState();
    user = FirebaseAuth.instance.currentUser;
  }

  // REFRESH PROFILE
  Future<void> refreshProfile() async {
    await FirebaseAuth.instance.currentUser?.reload();

    if (!mounted) return;

    setState(() {
      user = FirebaseAuth.instance.currentUser;
    });
  }

  // OPEN PERSONAL INFORMATION
  Future<void> openPersonalInfo() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const PersonalInfoPage(),
      ),
    );

    await refreshProfile();
  }

  // PICK IMAGE FROM GALLERY AND UPLOAD
  Future<void> pickProfileImage() async {
    if (uploading) return;

    try {
      final XFile? image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 800,
      );

      if (image == null) return;

      final currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser == null) {
        showMessage('Please login first');
        return;
      }

      setState(() {
        uploading = true;
      });

      // Read image bytes (works on Web and Mobile)
      final bytes = await image.readAsBytes();

      // Firebase Storage reference
      final Reference ref = FirebaseStorage.instance
          .ref()
          .child('profile_images')
          .child(currentUser.uid)
          .child('profile.jpg');

      // Upload image
      await ref.putData(
        bytes,
        SettableMetadata(
          contentType: 'image/jpeg',
        ),
      );

      // Get uploaded image URL
      final String photoURL = await ref.getDownloadURL();

      // Update Firebase Auth profile
      await currentUser.updatePhotoURL(photoURL);

      // Update Firestore user data
      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .set({
        'uid': currentUser.uid,
        'name': currentUser.displayName ?? '',
        'email': currentUser.email ?? '',
        'photoURL': photoURL,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Refresh Firebase Auth user
      await currentUser.reload();

      if (!mounted) return;

      setState(() {
        user = FirebaseAuth.instance.currentUser;
      });

      showMessage('Profile picture updated successfully!');
    } on FirebaseException catch (e) {
      debugPrint('Firebase Error Code: ${e.code}');
      debugPrint('Firebase Error Message: ${e.message}');

      if (mounted) {
        showMessage('Upload failed: ${e.code}');
      }
    } catch (e) {
      debugPrint('Profile Image Error: $e');

      if (mounted) {
        showMessage('Image upload failed. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() {
          uploading = false;
        });
      }
    }
  }

  // SNACKBAR
  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: smartGreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = user;
    final String? imageUrl = currentUser?.photoURL;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final pageBackground = isDark ? const Color(0xFF10251A) : smartBackground;

    final cardBackground = isDark ? const Color(0xFF193526) : Colors.white;

    final headingColor = isDark ? const Color(0xFF81C995) : smartDarkGreen;

    final primaryText = isDark ? const Color(0xFFF2F8F3) : Colors.black87;

    final secondaryText = isDark ? const Color(0xFFB5C8B9) : Colors.grey;

    final iconTileBackground =
        isDark ? const Color(0xFF244A33) : smartLightGreen;

    return Scaffold(
      backgroundColor: pageBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // MAIN LAYOUT HEADER
              const SizedBox(height: 10),

              // PROFILE HEADER CARD
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 25,
                  horizontal: 15,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF087A3D),
                      Color(0xFF065F46),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Column(
                  children: [
                    Stack(
                      children: [
                        CircleAvatar(
                          radius: 58,
                          backgroundColor: Colors.white,
                          backgroundImage:
                              imageUrl != null && imageUrl.isNotEmpty
                                  ? NetworkImage(imageUrl)
                                  : null,
                          child: imageUrl == null || imageUrl.isEmpty
                              ? const Icon(
                                  Icons.person,
                                  size: 65,
                                  color: smartGreen,
                                )
                              : null,
                        ),

                        // CAMERA BUTTON
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: InkWell(
                            onTap: uploading ? null : pickProfileImage,
                            borderRadius: BorderRadius.circular(50),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: uploading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: smartGreen,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.camera_alt,
                                      color: smartGreen,
                                      size: 20,
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 17),
                    Text(
                      currentUser?.displayName ?? 'SmartSpent User',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      currentUser?.email ?? '',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // ACCOUNT
              Text(
                'Account',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: headingColor,
                ),
              ),

              const SizedBox(height: 14),

              profileMenuCard(
                icon: Icons.person_outline,
                title: 'Personal Information',
                subtitle: 'View your account details',
                onTap: openPersonalInfo,
                cardColor: cardBackground,
                iconBackground: iconTileBackground,
                titleColor: primaryText,
                subtitleColor: secondaryText,
                trailingColor: secondaryText,
              ),

              const SizedBox(height: 25),

              // PREFERENCES
              Text(
                'Preferences',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: headingColor,
                ),
              ),

              const SizedBox(height: 14),

              // APPEARANCE PAGE
              profileMenuCard(
                icon: Icons.palette_outlined,
                title: 'Appearance',
                subtitle: 'Customize your app experience',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AppearancePage(),
                    ),
                  );
                },
                cardColor: cardBackground,
                iconBackground: iconTileBackground,
                titleColor: primaryText,
                subtitleColor: secondaryText,
                trailingColor: secondaryText,
              ),

              // CHANGE PASSWORD PAGE
              profileMenuCard(
                icon: Icons.security_outlined,
                title: 'Change Password',
                subtitle: 'Update your account password',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ChangePasswordPage(),
                    ),
                  );
                },
                cardColor: cardBackground,
                iconBackground: iconTileBackground,
                titleColor: primaryText,
                subtitleColor: secondaryText,
                trailingColor: secondaryText,
              ),

              const SizedBox(height: 25),
              ListTile(
                leading: const Icon(
                  Icons.verified_user_outlined,
                  color: Color(0xFF65AD42),
                ),
                title: const Text('Legal & Privacy'),
                subtitle: const Text(
                  'Privacy, terms and data protection',
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const LegalPrivacyScreen(),
                    ),
                  );
                },
              ),
              // LOGOUT
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Logout'),
                        content: const Text(
                          'Are you sure you want to logout?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () {
                              Navigator.pop(context, false);
                            },
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.pop(context, true);
                            },
                            child: const Text(
                              'Logout',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true) {
                      await FirebaseAuth.instance.signOut();

                      if (mounted) {
                        setState(() {
                          user = null;
                        });
                      }
                    }
                  },
                  icon: const Icon(Icons.logout),
                  label: const Text(
                    'Logout',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        isDark ? const Color(0xFF193526) : Colors.white,
                    foregroundColor: Colors.red,
                    elevation: 2,
                    padding: const EdgeInsets.symmetric(
                      vertical: 18,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 25),

              Center(
                child: Text(
                  'SmartSpent • Manage your money smartly',
                  style: TextStyle(
                    fontSize: 12,
                    color: secondaryText,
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

// PROFILE MENU CARD
Widget profileMenuCard({
  required IconData icon,
  required String title,
  required String subtitle,
  required VoidCallback onTap,
  required Color cardColor,
  required Color iconBackground,
  required Color titleColor,
  required Color subtitleColor,
  required Color trailingColor,
}) {
  return Container(
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(
      color: cardColor,
      borderRadius: BorderRadius.circular(20),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.04),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 13,
      ),
      leading: Container(
        width: 55,
        height: 55,
        decoration: BoxDecoration(
          color: iconBackground,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(
          icon,
          color: smartGreen,
          size: 28,
        ),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 16,
          color: titleColor,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          subtitle,
          style: TextStyle(
            fontSize: 12,
            color: subtitleColor,
          ),
        ),
      ),
      trailing: Icon(
        Icons.chevron_right,
        color: trailingColor,
      ),
    ),
  );
}
