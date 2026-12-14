import 'package:flutter/material.dart';

class TermsConditionsPage extends StatelessWidget {
  const TermsConditionsPage({super.key});

  static const green = Color(0xFF087A3D);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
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
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SmartSpend Terms & Conditions',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: green,
              ),
            ),
            SizedBox(height: 10),
            Text(
              'Welcome to SmartSpend. By creating an account and using '
              'this application, you agree to the following terms.',
              style: TextStyle(fontSize: 15, height: 1.6),
            ),
            SizedBox(height: 25),
            Text(
              '1. Use of the Application',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'SmartSpend is a personal finance and expense tracking '
              'application. Users can record and manage their personal '
              'income and expenses.',
              style: TextStyle(fontSize: 15, height: 1.6),
            ),
            SizedBox(height: 20),
            Text(
              '2. User Account',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Users are responsible for providing accurate information '
              'and keeping their login credentials secure. Users must '
              'not share their account with unauthorized individuals.',
              style: TextStyle(fontSize: 15, height: 1.6),
            ),
            SizedBox(height: 20),
            Text(
              '3. Financial Information',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'The application helps users track their personal finances. '
              'SmartSpend is not a banking service or professional '
              'financial advisory service.',
              style: TextStyle(fontSize: 15, height: 1.6),
            ),
            SizedBox(height: 20),
            Text(
              '4. Responsible Use',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Users agree to use the application responsibly and not '
              'attempt to damage, misuse, or interfere with its services.',
              style: TextStyle(fontSize: 15, height: 1.6),
            ),
            SizedBox(height: 20),
            Text(
              '5. Agreement',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'By checking the agreement checkbox during registration, '
              'you confirm that you have read and agree to these terms.',
              style: TextStyle(fontSize: 15, height: 1.6),
            ),
            SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}