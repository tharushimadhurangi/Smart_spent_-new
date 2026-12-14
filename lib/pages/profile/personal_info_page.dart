
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';

const Color smartGreen = Color(0xFF087A3D);
const Color smartDarkGreen = Color(0xFF075D32);
const Color smartMint = Color(0xFFEAF7EE);
const Color smartBackground = Color(0xFFF3FAF6);

class PersonalInfoPage extends StatelessWidget {
  const PersonalInfoPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    final String fullName =
        user?.displayName?.trim().isNotEmpty == true
            ? user!.displayName!
            : 'Your Name';

    final String email = user?.email ?? 'Email not available';

    return Scaffold(
      backgroundColor: smartBackground,
      appBar: AppBar(
        backgroundColor: smartBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: smartDarkGreen,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: smartSpentLogo(),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              const SizedBox(height: 15),
              const Text(
                'Personal Information',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: smartDarkGreen,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your account details',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 35),

              // PROFILE PHOTO
              CircleAvatar(
                radius: 65,
                backgroundColor: Colors.white,
                backgroundImage: user?.photoURL != null
                    ? NetworkImage(user!.photoURL!)
                    : null,
                child: user?.photoURL == null
                    ? const Icon(
                        Icons.person,
                        size: 75,
                        color: smartGreen,
                      )
                    : null,
              ),

              const SizedBox(height: 18),

              Text(
                fullName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: smartDarkGreen,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                email,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black54,
                ),
              ),

              const SizedBox(height: 35),

              // ACCOUNT DETAILS CARD
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Account Details',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: smartDarkGreen,
                      ),
                    ),
                    const SizedBox(height: 25),

                    detailItem(
                      icon: Icons.person_outline,
                      label: 'Full Name',
                      value: fullName,
                    ),

                    const SizedBox(height: 22),

                    detailItem(
                      icon: Icons.email_outlined,
                      label: 'Email Address',
                      value: email,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // INFORMATION NOTE
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: smartMint,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      color: smartGreen,
                      size: 25,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'These details were provided when you created your SmartSpent account.',
                        style: TextStyle(
                          fontSize: 13,
                          color: smartDarkGreen,
                          height: 1.5,
                        ),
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

  // DETAIL ITEM
  Widget detailItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: Colors.black54,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FBF9),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: const Color(0xFFDDE9E0),
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: smartGreen,
                size: 23,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ),
              const Icon(
                Icons.verified,
                color: smartGreen,
                size: 19,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // SMARTSPENT LOGO
  Widget smartSpentLogo() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'S',
          style: GoogleFonts.lilitaOne(
            fontSize: 40,
            color: smartGreen,
          ),
        ),
        const SizedBox(width: 2),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'mart',
              style: GoogleFonts.lilitaOne(
                fontSize: 15,
                color: smartGreen,
              ),
            ),
            Text(
              'pend',
              style: GoogleFonts.lilitaOne(
                fontSize: 15,
                color: smartGreen,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
