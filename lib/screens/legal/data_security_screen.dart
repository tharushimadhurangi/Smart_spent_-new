import 'package:flutter/material.dart';
import 'privacy_policy_screen.dart';

class DataSecurityScreen extends StatelessWidget {
  const DataSecurityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const LegalDocumentScreen(
      title: 'Data Security',
      subtitle: 'Protecting your financial information',
      icon: Icons.shield_outlined,
      sections: {
        '1. Authentication': 'SmartSpent uses Firebase Authentication '
            'to manage user authentication.',
        '2. Cloud Storage': 'Application information may be stored '
            'using Firebase cloud services.',
        '3. Access Control': 'The application is designed to restrict '
            'access to user-specific information. '
            'Access controls must be verified through '
            'security testing before release.',
        '4. Password Security': 'Users should use strong passwords and '
            'avoid sharing authentication credentials.',
        '5. Sensitive Information': 'Do not enter banking passwords, PINs, '
            'OTP codes or card security codes.',
        '6. Device Security': 'Users should protect their devices using '
            'screen locks and current security updates.',
        '7. Export Security': 'Exported PDF, CSV and image reports may '
            'contain private financial information. '
            'Users should protect these files.',
        '8. Security Assessment': 'Vulnerability assessment and security '
            'testing are planned before public release.',
        '9. Security Limitations': 'No software system can guarantee '
            'complete protection against every threat.',
        '10. Security Contact': 'Official security reporting contact '
            'details are pending release approval.',
      },
    );
  }
}
