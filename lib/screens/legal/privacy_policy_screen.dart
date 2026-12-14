import 'package:flutter/material.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const LegalDocumentScreen(
      title: 'Privacy Policy',
      subtitle: 'How SmartSpent handles your information',
      icon: Icons.privacy_tip_outlined,
      sections: {
        '1. Introduction': 'SmartSpent is a personal expense management '
            'application designed to help users manage '
            'their financial records.',
        '2. Information We Collect':
            'SmartSpent may process your name, email address, '
                'profile image, income, expenses, bills, savings '
                'goals, categories and manually entered bank '
                'account information.',
        '3. Use of Information': 'Information is used to manage user accounts, '
            'provide financial reports, calculate savings, '
            'manage bills and support application functionality.',
        '4. Financial Information': 'SmartSpent is not a banking application. '
            'Users should not enter banking passwords, '
            'PIN numbers, OTP codes or card security codes.',
        '5. Data Storage': 'Application information may be stored using '
            'Firebase cloud services and local device storage.',
        '6. Third-Party Services': 'SmartSpent uses services such as Firebase '
            'Authentication, Cloud Firestore, Firebase Storage '
            'and Google Sign-In where enabled.',
        '7. Data Security': 'The application is designed to use authentication '
            'and access controls to protect user information. '
            'No electronic storage system can guarantee '
            'absolute security.',
        '8. Financial Reports': 'Users may export financial information. '
            'Exported files should be stored and shared securely.',
        '9. Data Retention': 'The final data retention periods and backup '
            'deletion procedures will be confirmed before '
            'public release.',
        '10. User Rights': 'Subject to applicable law, users may request '
            'access, correction or deletion of their '
            'personal information.',
        '11. Account Deletion': 'Account deletion functionality is under '
            'development. The final deletion procedure '
            'will be confirmed before public release.',
        '12. Policy Updates': 'This policy may be updated when application '
            'features or legal requirements change.',
        '13. Contact Information':
            'Official publisher and privacy support contact '
                'details are pending release approval.',
      },
    );
  }
}

class LegalDocumentScreen extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Map<String, String> sections;

  const LegalDocumentScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.sections,
  });

  static const Color green = Color(0xFF65AD42);
  static const Color darkGreen = Color(0xFF24492F);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final background =
        isDark ? const Color(0xFF111B15) : const Color(0xFFF3F7EF);

    final cardColor = isDark ? const Color(0xFF202C24) : Colors.white;

    final textColor = isDark ? Colors.white : const Color(0xFF243329);

    final accent = isDark ? const Color(0xFFB9F568) : darkGreen;

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: Text(title),
        backgroundColor: background,
        foregroundColor: textColor,
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFCDE8BD),
                    Color(0xFFA8D98B),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  Icon(
                    icon,
                    size: 60,
                    color: darkGreen,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: darkGreen,
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: darkGreen,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Draft - Pending Release Review',
                    style: TextStyle(
                      color: darkGreen,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ...sections.entries.map(
              (section) => Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: green.withValues(alpha: 0.12),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      section.key,
                      style: TextStyle(
                        color: accent,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SelectableText(
                      section.value,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 14,
                        height: 1.7,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 15),
            FilledButton.icon(
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Back'),
              style: FilledButton.styleFrom(
                backgroundColor: darkGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Center(
              child: Text(
                'SmartSpent | Version 1.0.0',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
