import 'package:flutter/material.dart';

import 'privacy_policy_screen.dart';
import 'terms_conditions_screen.dart' as terms;
import 'financial_disclaimer_screen.dart';
import 'data_security_screen.dart';
import 'delete_account_screen.dart' as deletion;

class LegalPrivacyScreen extends StatelessWidget {
  const LegalPrivacyScreen({super.key});

  static const Color green = Color(0xFF65AD42);
  static const Color darkGreen = Color(0xFF24492F);

  void openPage(BuildContext context, Widget page) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => page,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final background =
        isDark ? const Color(0xFF111B15) : const Color(0xFFF3F7EF);

    final cardColor = isDark ? const Color(0xFF202C24) : Colors.white;

    final textColor = isDark ? Colors.white : const Color(0xFF243329);

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text('Legal & Privacy'),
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
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFCDE8BD),
                    Color(0xFFA8D98B),
                  ],
                ),
                borderRadius: BorderRadius.circular(26),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    color: darkGreen,
                    size: 60,
                  ),
                  SizedBox(height: 18),
                  Text(
                    'Your Privacy Matters',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: darkGreen,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Understand your rights and how '
                    'SmartSpent handles your information.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: darkGreen,
                      fontSize: 13,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Legal Documents',
              style: TextStyle(
                color: textColor,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),
            buildMenuItem(
              cardColor: cardColor,
              icon: Icons.privacy_tip_outlined,
              title: 'Privacy Policy',
              subtitle: 'How we handle your personal data',
              onTap: () => openPage(
                context,
                const PrivacyPolicyScreen(),
              ),
            ),
            buildMenuItem(
              cardColor: cardColor,
              icon: Icons.description_outlined,
              title: 'Terms & Conditions',
              subtitle: 'Application usage terms',
              onTap: () => openPage(
                context,
                const terms.TermsConditionsScreen(),
              ),
            ),
            buildMenuItem(
              cardColor: cardColor,
              icon: Icons.gavel_rounded,
              title: 'Financial Disclaimer',
              subtitle: 'Financial information limitations',
              onTap: () => openPage(
                context,
                const FinancialDisclaimerScreen(),
              ),
            ),
            buildMenuItem(
              cardColor: cardColor,
              icon: Icons.shield_outlined,
              title: 'Data Security',
              subtitle: 'Protecting your information',
              onTap: () => openPage(
                context,
                const DataSecurityScreen(),
              ),
            ),
            buildMenuItem(
              cardColor: cardColor,
              icon: Icons.menu_book_outlined,
              title: 'Open Source Licenses',
              subtitle: 'Third-party software licenses',
              onTap: () {
                showLicensePage(
                  context: context,
                  applicationName: 'SmartSpent',
                  applicationVersion: '1.0.0',
                  applicationIcon: const Padding(
                    padding: EdgeInsets.all(16),
                    child: Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 48,
                      color: green,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            Text(
              'Account & Support',
              style: TextStyle(
                color: textColor,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),
            buildMenuItem(
              cardColor: cardColor,
              icon: Icons.support_agent_rounded,
              title: 'Help & Support',
              subtitle: 'Support and privacy inquiries',
              onTap: () => showSupportDialog(context),
            ),
            buildMenuItem(
              cardColor: cardColor,
              icon: Icons.delete_outline_rounded,
              title: 'Delete Account',
              subtitle: 'Manage account deletion',
              color: Colors.redAccent,
              onTap: () => openPage(
                context,
                const deletion.DeleteAccountScreen(),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton.icon(
                onPressed: () => Navigator.maybePop(context),
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('Back to Profile'),
                style: FilledButton.styleFrom(
                  backgroundColor: darkGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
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
            const SizedBox(height: 8),
            const Center(
              child: Text(
                'Legal documents pending release review',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void showSupportDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          icon: const Icon(
            Icons.support_agent_rounded,
            color: green,
            size: 45,
          ),
          title: const Text('SmartSpent Support'),
          content: const Text(
            'Official support and privacy contact '
            'details will be available before '
            'public release.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Widget buildMenuItem({
    required Color cardColor,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color color = green,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: color.withValues(alpha: 0.10),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 8,
        ),
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            color: color,
            size: 23,
          ),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: color == Colors.redAccent ? color : null,
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ),
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: color,
        ),
        onTap: onTap,
      ),
    );
  }
}
