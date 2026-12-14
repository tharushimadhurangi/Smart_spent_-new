import 'package:flutter/material.dart';

import '../../services/account_deletion_service.dart';

class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final AccountDeletionService _service = AccountDeletionService();

  final TextEditingController _passwordController = TextEditingController();

  final TextEditingController _confirmationController = TextEditingController();

  bool accepted = false;
  bool isDeleting = false;
  bool hidePassword = true;

  static const Color red = Color(0xFFD64545);
  static const Color darkGreen = Color(0xFF24492F);

  bool get isDark => Theme.of(context).brightness == Brightness.dark;

  Color get backgroundColor =>
      isDark ? const Color(0xFF111B15) : const Color(0xFFF3F7EF);

  Color get cardColor => isDark ? const Color(0xFF202C24) : Colors.white;

  Color get textColor => isDark ? Colors.white : const Color(0xFF243329);

  bool get canDelete =>
      AccountDeletionService.backendReady &&
      _service.supportsPasswordAuthentication &&
      !isDeleting &&
      accepted &&
      _confirmationController.text.trim() == 'DELETE' &&
      _passwordController.text.isNotEmpty;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  Future<void> confirmDeletion() async {
    if (!canDelete) return;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          icon: const Icon(
            Icons.warning_amber_rounded,
            color: red,
            size: 45,
          ),
          title: const Text('Delete Account?'),
          content: const Text(
            'Your account and associated data will be '
            'permanently deleted. This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    await deleteAccount();
  }

  Future<void> deleteAccount() async {
    if (!canDelete) return;

    FocusScope.of(context).unfocus();

    setState(() {
      isDeleting = true;
    });

    try {
      await _service.deleteAccount(
        confirmation: _confirmationController.text,
        password: _passwordController.text,
      );

      if (!mounted) return;

      _passwordController.clear();
      _confirmationController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account deleted successfully.'),
          backgroundColor: darkGreen,
        ),
      );

      Navigator.of(context).pushNamedAndRemoveUntil(
        '/',
        (route) => false,
      );
    } catch (error) {
      if (!mounted) return;

      _passwordController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_service.getErrorMessage(error)),
          backgroundColor: red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isDeleting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !isDeleting,
      child: Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          title: const Text('Delete Account'),
          backgroundColor: backgroundColor,
          foregroundColor: textColor,
          automaticallyImplyLeading: !isDeleting,
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              buildHeader(),
              const SizedBox(height: 20),
              buildWarning(),
              const SizedBox(height: 20),
              buildDataList(),
              const SizedBox(height: 20),
              if (_service.supportsPasswordAuthentication)
                buildConfirmation()
              else
                buildNotice(
                  'Additional identity verification '
                  'is required for this sign-in method.',
                ),
              const SizedBox(height: 20),
              if (!AccountDeletionService.backendReady)
                buildNotice(
                  'Account deletion is under development. '
                  'Permanent deletion is currently disabled.',
                ),
              const SizedBox(height: 20),
              SizedBox(
                height: 56,
                child: FilledButton.icon(
                  onPressed: canDelete ? confirmDeletion : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: red,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: isDeleting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(
                          Icons.delete_forever_outlined,
                        ),
                  label: Text(
                    isDeleting ? 'Processing...' : 'Permanently Delete Account',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed:
                    isDeleting ? null : () => Navigator.maybePop(context),
                child: const Padding(
                  padding: EdgeInsets.all(14),
                  child: Text('Cancel'),
                ),
              ),
              const SizedBox(height: 24),
              const Center(
                child: Text(
                  'SmartSpent | Account & Privacy',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildHeader() {
    return Column(
      children: [
        Container(
          width: 95,
          height: 95,
          decoration: BoxDecoration(
            color: red.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.person_remove_outlined,
            size: 50,
            color: red,
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Delete your account?',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: red,
            fontSize: 25,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'This action cannot be undone.',
          textAlign: TextAlign.center,
          style: TextStyle(color: textColor),
        ),
      ],
    );
  }

  Widget buildWarning() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: red.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: red.withValues(alpha: 0.25),
        ),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: red),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Export any reports you want to keep. '
              'Previously exported files must be removed '
              'from your device separately.',
              style: TextStyle(
                color: red,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildDataList() {
    final items = <MapEntry<IconData, String>>[
      const MapEntry(
        Icons.person_outline,
        'Personal information',
      ),
      const MapEntry(
        Icons.receipt_long_outlined,
        'Income and expense records',
      ),
      const MapEntry(
        Icons.calendar_month_outlined,
        'Bills and reminders',
      ),
      const MapEntry(
        Icons.flag_outlined,
        'Savings goals and history',
      ),
      const MapEntry(
        Icons.account_balance_outlined,
        'Bank account records',
      ),
      const MapEntry(
        Icons.category_outlined,
        'Custom categories',
      ),
      const MapEntry(
        Icons.image_outlined,
        'Profile image',
      ),
      const MapEntry(
        Icons.lock_outline,
        'Authentication account',
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Data included in planned deletion',
            style: TextStyle(
              color: textColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          ...items.map(
            (item) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: red.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(item.key, color: red),
              ),
              title: Text(
                item.value,
                style: TextStyle(
                  color: textColor,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildConfirmation() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Confirm your identity',
            style: TextStyle(
              color: textColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _passwordController,
            obscureText: hidePassword,
            enabled: !isDeleting && AccountDeletionService.backendReady,
            autocorrect: false,
            enableSuggestions: false,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Current Password',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                onPressed: isDeleting
                    ? null
                    : () {
                        setState(() {
                          hidePassword = !hidePassword;
                        });
                      },
                icon: Icon(
                  hidePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Type DELETE to confirm',
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _confirmationController,
            enabled: !isDeleting,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.characters,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'DELETE',
              prefixIcon: const Icon(Icons.delete_outline),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 12),
          CheckboxListTile(
            value: accepted,
            activeColor: red,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            onChanged: isDeleting
                ? null
                : (value) {
                    setState(() {
                      accepted = value ?? false;
                    });
                  },
            title: Text(
              'I understand that my account and associated '
              'data will be permanently deleted.',
              style: TextStyle(
                color: textColor,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildNotice(String message) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline,
            color: Colors.orange,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: textColor,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
