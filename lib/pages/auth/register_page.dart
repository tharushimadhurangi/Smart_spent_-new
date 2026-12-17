import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../auth_gate.dart';
import '../onboarding/custom_s_logo_painter.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  bool obscurePassword = true;
  bool obscureConfirmPassword = true;
  bool hasMinLength = false;
  bool hasUppercase = false;
  bool hasLowercase = false;
  bool hasNumber = false;
  bool hasSpecialChar = false;
  bool agreeTerms = false;
  bool isLoading = false;
  bool isGoogleLoading = false;

  static const green = Color(0xFF087A3D);
  static const darkGreen = Color(0xFF075D32);
  static const mint = Color(0xFFEAF7EE);
  static const lightMint = Color(0xFFF5FBF6);
  static const textColor = Color(0xFF17251C);

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: darkGreen,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // TERMS & CONDITIONS POPUP
  void openTerms() {
    showPolicyDialog(
      title: 'Terms & Conditions',
      icon: Icons.description_outlined,
      content: '''
Welcome to SmartSpend.

Please read these Terms & Conditions before using the application.

1. Use of Application

SmartSpend is a personal finance and expense tracking application.
Users can record and manage their income and expenses.

2. User Account

Users are responsible for providing accurate information and
maintaining the security of their account credentials.

3. Financial Information

SmartSpend helps users track their finances.
It is not a banking service or professional financial advisory service.

4. Responsible Use

Users agree to use the application responsibly and not attempt
to misuse or interfere with its services.

5. Account Security

Users should keep their login credentials confidential and
notify the service provider if they suspect unauthorized access.

6. Agreement

By accepting these terms, you agree to use SmartSpend
according to these conditions.
''',
    );
  }

  // PRIVACY POLICY POPUP
  void openPrivacy() {
    showPolicyDialog(
      title: 'Privacy Policy',
      icon: Icons.privacy_tip_outlined,
      content: '''
SmartSpend Privacy Policy

This policy explains how SmartSpend may collect, use,
and store information when you use the application.

1. Information We Collect

Account information such as your name and email address,
as well as information entered into expense tracking features,
may be stored to provide app functionality.

2. How Information Is Used

Information may be used to manage your account, provide expense
tracking features, display financial records, and improve the app.

3. Data Storage

SmartSpend uses Firebase services for account authentication
and data storage.

4. Data Security

Reasonable measures should be used to protect personal
information. Users should keep their account credentials secure.

5. User Privacy

Your information should be handled according to the app's
privacy practices and applicable requirements.

6. Privacy Agreement

By accepting this policy, you acknowledge that your information
may be processed as described to provide SmartSpend services.
''',
    );
  }

  // COMMON POLICY DIALOG
  void showPolicyDialog({
    required String title,
    required String content,
    required IconData icon,
  }) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: Container(
            padding: const EdgeInsets.all(22),
            constraints: const BoxConstraints(
              maxHeight: 520,
            ),
            child: Column(
              children: [
                Container(
                  height: 55,
                  width: 55,
                  decoration: const BoxDecoration(
                    color: mint,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    color: green,
                    size: 29,
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: green,
                  ),
                ),

                const SizedBox(height: 12),

                const Divider(
                  color: Color(0xFFBBDCC5),
                ),

                const SizedBox(height: 10),

                Expanded(
                  child: SingleChildScrollView(
                    child: Text(
                      content,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.7,
                        color: textColor,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 15),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: green,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    child: const Text(
                      'Close',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // LIVE PASSWORD REQUIREMENTS CHECK
  void validatePasswordRequirements(String value) {
    setState(() {
      hasMinLength = value.length >= 8;
      hasUppercase = RegExp(r'[A-Z]').hasMatch(value);
      hasLowercase = RegExp(r'[a-z]').hasMatch(value);
      hasNumber = RegExp(r'[0-9]').hasMatch(value);
      hasSpecialChar = RegExp(r'[^A-Za-z0-9]').hasMatch(value);
    });
  }

  // PASSWORD FORM VALIDATOR
  String? passwordValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter a password';
    }
    if (value.length < 8) {
      return 'Password must be at least 8 characters';
    }
    if (!RegExp(r'[A-Z]').hasMatch(value)) {
      return 'Include at least one uppercase letter';
    }
    if (!RegExp(r'[a-z]').hasMatch(value)) {
      return 'Include at least one lowercase letter';
    }
    if (!RegExp(r'[0-9]').hasMatch(value)) {
      return 'Include at least one number';
    }
    if (!RegExp(r'[^A-Za-z0-9]').hasMatch(value)) {
      return 'Include at least one special character';
    }
    return null;
  }

  // PASSWORD CHECKLIST ROW
  Widget passwordRequirement(String label, bool isValid) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isValid ? Icons.check_circle_rounded : Icons.circle_outlined,
          size: 13,
          color: isValid ? green : const Color(0xFF9AA59D),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isValid ? FontWeight.w700 : FontWeight.w500,
            color: isValid ? darkGreen : const Color(0xFF7B877F),
          ),
        ),
      ],
    );
  }

  // EMAIL REGISTER
  Future<void> register() async {
    if (!_formKey.currentState!.validate()) return;

    if (!agreeTerms) {
      showMessage('Please accept Terms & Conditions first.');
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final credential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      final user = credential.user;

      if (user == null) {
        showMessage('Account creation failed.');
        return;
      }

      final fullName = nameController.text.trim();

      await user.updateDisplayName(fullName);

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({
        'uid': user.uid,
        'name': fullName,
        'email': emailController.text.trim(),
        'phone': '',
        'dob': '',
        'gender': '',
        'photoURL': user.photoURL ?? '',
        'termsAccepted': true,
        'privacyPolicyAccepted': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const AuthGate(),
        ),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      String message;

      switch (e.code) {
        case 'email-already-in-use':
          message = 'This email is already registered.';
          break;

        case 'weak-password':
          message = 'Please choose a stronger password.';
          break;

        case 'invalid-email':
          message = 'Invalid email address.';
          break;

        default:
          message = e.message ?? 'Registration failed.';
      }

      showMessage(message);
    } catch (e) {
      showMessage('Something went wrong.');
      debugPrint('Register error: $e');
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // GOOGLE REGISTER
  Future<void> googleSignUp() async {
    if (!agreeTerms) {
      showMessage('Please accept Terms & Conditions first.');
      return;
    }

    setState(() {
      isGoogleLoading = true;
    });

    try {
      final provider = GoogleAuthProvider();

      final result =
          await FirebaseAuth.instance.signInWithPopup(provider);

      final user = result.user;

      if (user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .set({
          'uid': user.uid,
          'name': user.displayName ?? '',
          'email': user.email ?? '',
          'phone': '',
          'dob': '',
          'gender': '',
          'photoURL': user.photoURL ?? '',
          'termsAccepted': true,
          'privacyPolicyAccepted': true,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const AuthGate(),
        ),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      showMessage(e.message ?? 'Google signup failed.');
    } catch (e) {
      showMessage('Google signup failed.');
      debugPrint('Google signup error: $e');
    } finally {
      if (mounted) {
        setState(() {
          isGoogleLoading = false;
        });
      }
    }
  }

  InputDecoration inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: Color(0xFF87948B),
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      prefixIcon: Icon(
        icon,
        color: green,
        size: 22,
      ),
      suffixIcon: suffix,
      filled: true,
      fillColor: mint,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 17,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(
          color: Color(0xFFBBDCC5),
          width: 1.3,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(
          color: green,
          width: 2,
        ),
      ),
    );
  }

  Widget buildLogo() {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(
            size: const Size(78, 88),
            painter: CustomSLogoPainter(color: green),
          ),
          const SizedBox(width: 2),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'mart',
                style: TextStyle(
                  fontSize: 31,
                  height: 0.95,
                  fontWeight: FontWeight.w900,
                  color: green,
                ),
              ),
              Text(
                'pend',
                style: TextStyle(
                  fontSize: 31,
                  height: 0.95,
                  fontWeight: FontWeight.w900,
                  color: green,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: textColor,
        ),
      ),
    );
  }

  Widget googleIcon() {
    return SvgPicture.string(
      '''
      <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48">
        <path fill="#4285F4" d="M43.6 24.5c0-1.4-.1-2.8-.4-4.1H24v7.8h11a9.4 9.4 0 0 1-4.1 6.2v5.1h6.6c3.9-3.6 6.1-8.8 6.1-15z"/>
        <path fill="#34A853" d="M24 44c5.5 0 10.1-1.8 13.5-4.9l-6.6-5.1c-1.8 1.2-4.1 2-6.9 2-5.3 0-9.8-3.6-11.4-8.4H5.8v5.3A20 20 0 0 0 24 44z"/>
        <path fill="#FBBC05" d="M12.6 27.6a12 12 0 0 1 0-7.2v-5.3H5.8a20 20 0 0 0 0 17.8z"/>
        <path fill="#EA4335" d="M24 12c3 0 5.7 1 7.8 3.1l5.8-5.8C34.1 6 29.5 4 24 4A20 20 0 0 0 5.8 15.1l6.8 5.3C14.2 15.6 18.7 12 24 12z"/>
      </svg>
      ''',
      width: 25,
      height: 25,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              top: -65,
              right: -65,
              child: Container(
                height: 190,
                width: 190,
                decoration: const BoxDecoration(
                  color: lightMint,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              bottom: -80,
              left: -70,
              child: Container(
                height: 180,
                width: 250,
                decoration: const BoxDecoration(
                  color: mint,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 25),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 25),

                    Center(child: buildLogo()),

                    const SizedBox(height: 22),

                    const Center(
                      child: Text(
                        'Create Your Account',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: textColor,
                        ),
                      ),
                    ),

                    const SizedBox(height: 9),

                    const Center(
                      child: Text(
                        'Start your journey towards smarter\n'
                        'money management with SmartSpend.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF66736A),
                        ),
                      ),
                    ),

                    const SizedBox(height: 25),

                    fieldLabel('Full Name'),

                    TextFormField(
                      controller: nameController,
                      keyboardType: TextInputType.name,
                      textCapitalization: TextCapitalization.words,
                      decoration: inputDecoration(
                        hint: 'Enter your full name',
                        icon: Icons.person_outline_rounded,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter your full name';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 17),

                    fieldLabel('Email Address'),

                    TextFormField(
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: inputDecoration(
                        hint: 'Enter your email address',
                        icon: Icons.email_outlined,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter your email';
                        }

                        if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$')
                            .hasMatch(value.trim())) {
                          return 'Enter a valid email address';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 17),

                    fieldLabel('Password'),

                    TextFormField(
                      controller: passwordController,
                      obscureText: obscurePassword,
                      onChanged: validatePasswordRequirements,
                      decoration: inputDecoration(
                        hint: 'Create a strong password',
                        icon: Icons.lock_outline,
                        suffix: IconButton(
                          onPressed: () {
                            setState(() {
                              obscurePassword = !obscurePassword;
                            });
                          },
                          icon: Icon(
                            obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: green,
                          ),
                        ),
                      ),
                      validator: passwordValidator,
                    ),

                    const SizedBox(height: 10),

                    // COMPACT INLINE PASSWORD REQUIREMENTS (NO BOX)
                    Padding(
                      padding: const EdgeInsets.only(top: 8, left: 2, right: 2),
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 7,
                        children: [
                          passwordRequirement('8+ characters', hasMinLength),
                          passwordRequirement('Uppercase (A-Z)', hasUppercase),
                          passwordRequirement('Lowercase (a-z)', hasLowercase),
                          passwordRequirement('Number (0-9)', hasNumber),
                          passwordRequirement('Special character', hasSpecialChar),
                        ],
                      ),
                    ),

                    const SizedBox(height: 17),

                    fieldLabel('Confirm Password'),

                    TextFormField(
                      controller: confirmPasswordController,
                      obscureText: obscureConfirmPassword,
                      decoration: inputDecoration(
                        hint: 'Re-enter your password',
                        icon: Icons.lock_reset_rounded,
                        suffix: IconButton(
                          onPressed: () {
                            setState(() {
                              obscureConfirmPassword =
                                  !obscureConfirmPassword;
                            });
                          },
                          icon: Icon(
                            obscureConfirmPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: green,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please confirm your password';
                        }

                        if (value != passwordController.text) {
                          return 'Passwords do not match';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 12),

                    // CHECKBOX + CLICKABLE POLICY LINKS
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Checkbox(
                          value: agreeTerms,
                          activeColor: green,
                          onChanged: (value) {
                            setState(() {
                              agreeTerms = value ?? false;
                            });
                          },
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Wrap(
                              children: [
                                const Text(
                                  'I agree to the ',
                                  style: TextStyle(fontSize: 12),
                                ),
                                GestureDetector(
                                  onTap: openTerms,
                                  child: const Text(
                                    'Terms & Conditions',
                                    style: TextStyle(
                                      color: green,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ),
                                const Text(
                                  ' and ',
                                  style: TextStyle(fontSize: 12),
                                ),
                                GestureDetector(
                                  onTap: openPrivacy,
                                  child: const Text(
                                    'Privacy Policy',
                                    style: TextStyle(
                                      color: green,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ),
                                const Text(
                                  '.',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // SIGN UP BUTTON
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: isLoading
                            ? null
                            : () {
                                if (!agreeTerms) {
                                  showMessage(
                                    'Please accept Terms & Conditions.',
                                  );
                                  return;
                                }

                                register();
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: isLoading
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Sign Up',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  SizedBox(width: 25),
                                  Icon(Icons.arrow_forward_rounded),
                                ],
                              ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    const Row(
                      children: [
                        Expanded(child: Divider()),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 15),
                          child: Text(
                            'OR',
                            style: TextStyle(
                              color: Colors.grey,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Expanded(child: Divider()),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // GOOGLE SIGNUP
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: OutlinedButton(
                        onPressed: isGoogleLoading
                            ? null
                            : () {
                                if (!agreeTerms) {
                                  showMessage(
                                    'Please accept Terms & Conditions.',
                                  );
                                  return;
                                }

                                googleSignUp();
                              },
                        style: OutlinedButton.styleFrom(
                          backgroundColor: mint,
                          foregroundColor: darkGreen,
                          side: const BorderSide(
                            color: Color(0xFF80C995),
                            width: 1.3,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: isGoogleLoading
                            ? const CircularProgressIndicator(
                                color: green,
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  googleIcon(),
                                  const SizedBox(width: 12),
                                  const Text(
                                    'Sign Up with Google',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: darkGreen,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Flexible(
                          child: Text(
                            'Already have an account?',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: textColor,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text(
                            'Log In',
                            style: TextStyle(
                              color: green,
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}