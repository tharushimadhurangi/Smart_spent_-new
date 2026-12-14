import 'package:flutter/material.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  static const green = Color(0xFF087A3D);
  static const textColor = Color(0xFF17251C);

  Widget section(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: green,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: const TextStyle(
              fontSize: 14,
              height: 1.7,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5FBF6),
      appBar: AppBar(
        title: const Text(
          'Privacy Policy',
          style: TextStyle(
            color: green,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: green),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.privacy_tip_outlined,
              color: green,
              size: 48,
            ),
            const SizedBox(height: 16),
            const Text(
              'SmartSpent Privacy Policy',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: green,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your privacy matters to us. This policy explains '
              'how SmartSpent collects, uses, stores, and protects '
              'your personal information.',
              style: TextStyle(
                fontSize: 14,
                height: 1.7,
                color: textColor,
              ),
            ),
            const SizedBox(height: 28),

            section(
              '1. Information We Collect',
              'SmartSpent may collect the following information:\n\n'
              '• Name and email address\n'
              '• Account authentication information\n'
              '• Profile details you choose to provide\n'
              '• Income, expenses, transactions, budgets, and '
              'financial records entered into the application\n'
              '• App preferences and settings\n\n'
              'We collect information necessary to provide '
              'the application features.',
            ),

            section(
              '2. Account Registration and Login',
              'Users can register using an email address and password '
              'or sign in using a Google account.\n\n'
              'Firebase Authentication is used to manage user '
              'authentication. SmartSpent does not directly store '
              'your Google account password.',
            ),

            section(
              '3. Financial Data Handling',
              'Financial information entered by users is used to '
              'provide expense tracking, income management, budget '
              'monitoring, and financial summaries.\n\n'
              'Your financial records are personal information '
              'and should not be shared with other users.',
            ),

            section(
              '4. Data Storage',
              'SmartSpent uses Firebase Cloud Firestore to store '
              'application data and Firebase Authentication to '
              'manage user accounts.\n\n'
              'Data access should be restricted using appropriate '
              'Firebase security rules so that users can access '
              'only their own records.',
            ),

            section(
              '5. How We Use Your Information',
              'Your information may be used to:\n\n'
              '• Create and manage your account\n'
              '• Provide financial tracking features\n'
              '• Display personal financial summaries\n'
              '• Save your profile and app preferences\n'
              '• Maintain and improve application functionality\n\n'
              'SmartSpent is designed to help users manage '
              'their personal finances.',
            ),

            section(
              '6. Data Sharing',
              'SmartSpent does not intend to sell users’ personal '
              'or financial information.\n\n'
              'Information may be processed by Firebase services '
              'as required to provide authentication and data '
              'storage functionality. Data may also be disclosed '
              'where required by applicable law.',
            ),

            section(
              '7. Data Security',
              'We aim to protect user information through appropriate '
              'security measures. These may include Firebase '
              'authentication, access restrictions, and secure '
              'data transmission.\n\n'
              'However, no electronic storage or transmission '
              'method can be guaranteed to be completely secure.',
            ),

            section(
              '8. Data Retention and Account Deletion',
              'Your information may be retained while your account '
              'remains active and as necessary to provide the '
              'application services.\n\n'
              'Users should be provided with a way to request '
              'account deletion and removal of associated personal '
              'and financial data. Actual deletion depends on '
              'the implemented application functionality.',
            ),

            section(
              '9. Children’s Privacy',
              'SmartSpent is not intended to knowingly collect '
              'personal information from children without '
              'appropriate consent where required by law.',
            ),

            section(
              '10. Changes to This Policy',
              'This Privacy Policy may be updated when application '
              'features or data handling practices change. '
              'Users should review the policy periodically.',
            ),

            section(
              '11. Contact Us',
              'If you have questions about this Privacy Policy '
              'or your personal data, please contact the '
              'SmartSpent development team through the '
              'application’s designated contact method.',
            ),

            const Divider(color: Colors.black12),
            const SizedBox(height: 12),

            const Text(
              'By creating a SmartSpent account, you acknowledge '
              'that you have read and understood this Privacy Policy.',
              style: TextStyle(
                fontSize: 13,
                height: 1.6,
                fontWeight: FontWeight.w500,
                color: textColor,
              ),
            ),

            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }
}