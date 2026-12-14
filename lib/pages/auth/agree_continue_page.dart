import 'package:flutter/material.dart';

class AgreeContinuePage extends StatefulWidget {
  final VoidCallback onAgree;

  const AgreeContinuePage({
    super.key,
    required this.onAgree,
  });

  @override
  State<AgreeContinuePage> createState() =>
      _AgreeContinuePageState();
}

class _AgreeContinuePageState extends State<AgreeContinuePage> {
  bool agreeTerms = false;

  static const green = Color(0xFF087A3D);
  static const darkGreen = Color(0xFF075D32);
  static const mint = Color(0xFFEAF7EE);
  static const textColor = Color(0xFF17251C);

  Widget buildSection(String title, String description, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: mint,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFBBDCC5),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: green,
            size: 27,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: Color(0xFF66736A),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: darkGreen,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Agreement',
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 85,
                  height: 85,
                  decoration: const BoxDecoration(
                    color: mint,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.verified_user_outlined,
                    color: green,
                    size: 45,
                  ),
                ),
              ),

              const SizedBox(height: 25),

              const Center(
                child: Text(
                  'Agree & Continue',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                    color: textColor,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              const Center(
                child: Text(
                  'Please review and accept our policies\n'
                  'before creating your SmartSpend account.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: Color(0xFF66736A),
                  ),
                ),
              ),

              const SizedBox(height: 30),

              buildSection(
                'Terms & Conditions',
                'By using SmartSpend, you agree to use the app '
                    'responsibly and provide accurate information. '
                    'You are responsible for maintaining the security '
                    'of your account.',
                Icons.description_outlined,
              ),

              buildSection(
                'Privacy Policy',
                'SmartSpend may store account and financial tracking '
                    'information to provide app features. Your personal '
                    'information should be handled securely and '
                    'according to the app privacy policy.',
                Icons.privacy_tip_outlined,
              ),

              buildSection(
                'User Responsibility',
                'SmartSpend is a personal expense tracking application. '
                    'You are responsible for the information you enter '
                    'and your account usage.',
                Icons.account_balance_wallet_outlined,
              ),

              const SizedBox(height: 10),

              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: const Color(0xFFBBDCC5),
                  ),
                ),
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: green,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: agreeTerms,
                  onChanged: (value) {
                    setState(() {
                      agreeTerms = value ?? false;
                    });
                  },
                  title: const Text(
                    'I have read and agree to the Terms & Conditions '
                    'and Privacy Policy.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 25),

              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: agreeTerms
                      ? widget.onAgree
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: green,
                    disabledBackgroundColor:
                        const Color(0xFFBBDCC5),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Agree & Continue',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(width: 12),
                      Icon(Icons.arrow_forward_rounded),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 15),

              const Center(
                child: Text(
                  'Your financial journey starts here.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF66736A),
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