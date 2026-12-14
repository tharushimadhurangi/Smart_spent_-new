import 'package:flutter/material.dart';
import 'privacy_policy_screen.dart';

class FinancialDisclaimerScreen extends StatelessWidget {
  const FinancialDisclaimerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const LegalDocumentScreen(
      title: 'Financial Disclaimer',
      subtitle: 'Important financial information',
      icon: Icons.gavel_rounded,
      sections: {
        '1. Informational Purpose':
            'SmartSpent is designed for personal financial '
                'record keeping and expense management.',
        '2. No Professional Advice':
            'The application does not provide professional '
                'financial, investment, accounting, tax '
                'or legal advice.',
        '3. Data Accuracy': 'Financial results depend on the accuracy '
            'and completeness of information entered '
            'by the user.',
        '4. Financial Health Score':
            'Financial health scores are informational '
                'indicators and are not official credit ratings.',
        '5. Savings Goals': 'Savings projections are estimates and '
            'do not guarantee future financial outcomes.',
        '6. Bank Account Balances': 'Manually recorded account balances are '
            'not official bank statements.',
        '7. Reports and Charts': 'Users should independently verify reports '
            'before using them for important decisions.',
        '8. Professional Consultation':
            'Users should consult qualified professionals '
                'when making significant financial decisions.',
        '9. User Responsibility': 'Users remain responsible for their own '
            'financial decisions and transactions.',
      },
    );
  }
}
