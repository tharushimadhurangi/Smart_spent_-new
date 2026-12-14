
import 'package:flutter/material.dart';

class TermsConditionsPage extends StatelessWidget {
  const TermsConditionsPage({super.key});

  static const green = Color(0xFF087A3D);
  static const textColor = Color(0xFF17251C);
  static const backgroundColor = Color(0xFFF5FBF6);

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
      backgroundColor: backgroundColor,

      appBar: AppBar(
        title: const Text(
          'Terms & Conditions',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: green,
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
              Icons.description_outlined,
              color: green,
              size: 48,
            ),

            const SizedBox(height: 16),

            const Text(
              'SmartSpent Terms & Conditions',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: green,
              ),
            ),

            const SizedBox(height: 10),

            const Text(
              'Welcome to SmartSpent. These Terms & Conditions '
              'explain the rules and responsibilities for using '
              'our personal finance management application. '
              'By creating an account or using SmartSpent, '
              'you agree to these terms.',
              style: TextStyle(
                fontSize: 14,
                height: 1.7,
                color: textColor,
              ),
            ),

            const SizedBox(height: 28),

            section(
              '1. Use of the Application',
              'SmartSpent is a personal finance and expense '
              'tracking application designed to help users '
              'manage their income, expenses, budgets, and '
              'financial records.\n\n'
              'Users may use the application for personal '
              'financial management and tracking purposes.',
            ),

            section(
              '2. User Account Registration',
              'Users must provide accurate information when '
              'creating an account.\n\n'
              'Users are responsible for maintaining the '
              'confidentiality of their login credentials '
              'and for activities performed through their '
              'accounts.\n\n'
              'Users should notify the development team if '
              'they suspect unauthorized access to their account.',
            ),

            section(
              '3. Financial Information',
              'Users are responsible for the accuracy of the '
              'income, expense, budget, and transaction '
              'information they enter into SmartSpent.\n\n'
              'The application displays and organizes '
              'information based on the data provided by users. '
              'Incorrect data may result in inaccurate '
              'financial summaries or calculations.',
            ),

            section(
              '4. Financial Disclaimer',
              'SmartSpent is a personal finance tracking tool '
              'and is not a bank, financial institution, '
              'investment platform, or professional financial '
              'advisory service.\n\n'
              'The application does not guarantee financial '
              'accuracy, savings, profits, or improvements '
              'in a user’s financial situation.\n\n'
              'Users should make their own financial decisions '
              'and seek professional advice when necessary.',
            ),

            section(
              '5. Data Storage and Privacy',
              'SmartSpent uses Firebase services for account '
              'authentication and application data storage.\n\n'
              'Users’ personal and financial information may '
              'be processed to provide the application’s '
              'features, in accordance with the Privacy Policy.\n\n'
              'Users should review the SmartSpent Privacy '
              'Policy before using the application.',
            ),

            section(
              '6. Responsible Use',
              'Users agree to use SmartSpent responsibly and '
              'lawfully.\n\n'
              'Users must not:\n\n'
              '• Attempt unauthorized access to other accounts\n'
              '• Access or modify other users’ financial records\n'
              '• Disrupt or damage application functionality\n'
              '• Use the application for illegal activities\n'
              '• Attempt to bypass security mechanisms\n'
              '• Upload harmful content or malicious code',
            ),

            section(
              '7. Application Availability',
              'SmartSpent is provided as an application service. '
              'Features may be updated, modified, temporarily '
              'unavailable, or discontinued as part of '
              'maintenance and development.\n\n'
              'We cannot guarantee uninterrupted availability '
              'or that the application will always be free '
              'from errors.',
            ),

            section(
              '8. Account Suspension or Termination',
              'Access to the application may be restricted '
              'where there is suspected misuse, unauthorized '
              'activity, violation of these terms, or a '
              'security concern.\n\n'
              'Users may request account deletion subject '
              'to the available account management features '
              'and applicable data deletion procedures.',
            ),

            section(
              '9. Limitation of Liability',
              'SmartSpent is provided for personal financial '
              'management purposes. Users are responsible '
              'for reviewing their own financial records '
              'and decisions.\n\n'
              'To the extent permitted by applicable law, '
              'the development team is not responsible for '
              'financial losses resulting from incorrect '
              'user entries, application interruptions, '
              'or reliance on application summaries.',
            ),

            section(
              '10. Changes to These Terms',
              'These Terms & Conditions may be updated when '
              'application features, services, or requirements '
              'change.\n\n'
              'Continued use of SmartSpent after changes '
              'are published may be subject to the updated '
              'terms. Users should review this page periodically.',
            ),

            section(
              '11. User Agreement',
              'By checking the Terms & Conditions agreement '
              'checkbox during registration, users confirm '
              'that they have read, understood, and agreed '
              'to these terms and the SmartSpent Privacy Policy.',
            ),

            const Divider(color: Colors.black12),

            const SizedBox(height: 12),

            const Text(
              'Thank you for using SmartSpent!',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: green,
              ),
            ),

            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }
}
