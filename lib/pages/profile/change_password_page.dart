
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() =>
      _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();

  // Separate controllers for each password field
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _hideCurrent = true;
  bool _hideNew = true;
  bool _hideConfirm = true;
  bool _loading = false;

  final Color green = const Color(0xFF087A3D);

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool success = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            success ? green : Colors.red.shade700,
      ),
    );
  }

  Future<void> _changePassword() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.email == null) {
      _showMessage('Please login again.');
      return;
    }

    setState(() => _loading = true);

    try {
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: _currentPasswordController.text,
      );

      // Verify current password
      await user.reauthenticateWithCredential(credential);

      // Update password
      await user.updatePassword(
        _newPasswordController.text,
      );

      if (!mounted) return;

      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();

      _showMessage(
        'Password changed successfully!',
        success: true,
      );
    } on FirebaseAuthException catch (e) {
      String message;

      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
          message = 'Current password is incorrect.';
          break;

        case 'weak-password':
          message = 'Please choose a stronger password.';
          break;

        case 'requires-recent-login':
          message = 'Please login again and try.';
          break;

        case 'network-request-failed':
          message = 'Check your internet connection.';
          break;

        default:
          message = e.message ?? 'Password change failed.';
      }

      if (mounted) _showMessage(message);
    } catch (e) {
      if (mounted) {
        _showMessage('Something went wrong. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _passwordField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required bool hidden,
    required VoidCallback toggleVisibility,
    required String autofillHint,
    required Key fieldKey,
    String? Function(String?)? validator,
  }) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.nunito(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: theme.colorScheme.onSurface,
          ),
        ),

        const SizedBox(height: 9),

        TextFormField(
          key: fieldKey,
          controller: controller,
          obscureText: hidden,
          validator: validator,

          // Prevent browser autofill confusion
          autofillHints: [autofillHint],
          enableSuggestions: false,
          autocorrect: false,

          style: GoogleFonts.nunito(
            fontSize: 15,
            color: theme.colorScheme.onSurface,
          ),

          decoration: InputDecoration(
            hintText: hint,

            prefixIcon: Icon(
              Icons.lock_outline_rounded,
              color: green,
            ),

            suffixIcon: IconButton(
              onPressed: toggleVisibility,
              icon: Icon(
                hidden
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
            ),

            filled: true,
            fillColor: theme.colorScheme.surface,

            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: BorderSide(
                color: theme.dividerColor,
              ),
            ),

            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: BorderSide(
                color: theme.dividerColor,
              ),
            ),

            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: BorderSide(
                color: green,
                width: 1.8,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,

      appBar: AppBar(
        title: Text(
          'Change Password',
          style: GoogleFonts.nunito(
            fontSize: 21,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),

          child: Form(
            key: _formKey,

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    height: 85,
                    width: 85,

                    decoration: BoxDecoration(
                      color: green.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(25),
                    ),

                    child: Icon(
                      Icons.lock_reset_rounded,
                      size: 45,
                      color: green,
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                Center(
                  child: Text(
                    'Secure Your Account',
                    style: GoogleFonts.nunito(
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                Center(
                  child: Text(
                    'Update your password to keep your account safe.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.nunito(
                      fontSize: 14,
                      color: theme.textTheme.bodyMedium?.color,
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                // CURRENT PASSWORD
                _passwordField(
                  fieldKey: const ValueKey('current_password'),
                  label: 'Current Password',
                  hint: 'Enter current password',
                  controller: _currentPasswordController,
                  hidden: _hideCurrent,
                  autofillHint: AutofillHints.password,

                  toggleVisibility: () {
                    setState(() {
                      _hideCurrent = !_hideCurrent;
                    });
                  },

                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your current password';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 22),

                // NEW PASSWORD
                _passwordField(
                  fieldKey: const ValueKey('new_password'),
                  label: 'New Password',
                  hint: 'Enter new password',
                  controller: _newPasswordController,
                  hidden: _hideNew,
                  autofillHint: AutofillHints.newPassword,

                  toggleVisibility: () {
                    setState(() {
                      _hideNew = !_hideNew;
                    });
                  },

                  validator: (value) {
                    if (value == null || value.length < 6) {
                      return 'Password must contain at least 6 characters';
                    }

                    if (value == _currentPasswordController.text) {
                      return 'New password must be different';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 22),

                // CONFIRM NEW PASSWORD
                _passwordField(
                  fieldKey: const ValueKey('confirm_new_password'),
                  label: 'Confirm New Password',
                  hint: 'Re-enter new password',
                  controller: _confirmPasswordController,
                  hidden: _hideConfirm,
                  autofillHint: AutofillHints.newPassword,

                  toggleVisibility: () {
                    setState(() {
                      _hideConfirm = !_hideConfirm;
                    });
                  },

                  validator: (value) {
                    if (value != _newPasswordController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 18),

                Container(
                  padding: const EdgeInsets.all(14),

                  decoration: BoxDecoration(
                    color: green.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(15),
                  ),

                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        color: green,
                      ),

                      const SizedBox(width: 10),

                      Expanded(
                        child: Text(
                          'Use at least 6 characters and avoid sharing your password with anyone.',
                          style: GoogleFonts.nunito(
                            fontSize: 13,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  height: 55,

                  child: ElevatedButton(
                    onPressed: _loading ? null : _changePassword,

                    style: ElevatedButton.styleFrom(
                      backgroundColor: green,
                      foregroundColor: Colors.white,

                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),

                    child: _loading
                        ? const SizedBox(
                            height: 23,
                            width: 23,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Text(
                            'Change Password',
                            style: GoogleFonts.nunito(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
