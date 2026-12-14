import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/warranty_model.dart';

class WarrantyDetailsScreen extends StatelessWidget {
  final WarrantyModel warranty;

  const WarrantyDetailsScreen({
    super.key,
    required this.warranty,
  });

  static const green = Color(0xFF65AD42);

  Future<void> openDocument(BuildContext context) async {
    try {
      final uri = Uri.tryParse(warranty.documentUrl);

      if (uri == null || uri.scheme != 'https') {
        throw Exception('Invalid document URL');
      }

      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened) {
        throw Exception('Unable to open document');
      }
    } catch (_) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to open warranty document'),
        ),
      );
    }
  }

  Widget detail(String label, String value) {
    return ListTile(
      title: Text(label),
      subtitle: Text(value.isEmpty ? 'Not provided' : value),
    );
  }

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('dd MMM yyyy');
    final money = NumberFormat('#,##0.00');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Warranty Details'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF24492F),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.verified_user_outlined,
                    color: Colors.white,
                    size: 50,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    warranty.productName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    warranty.statusLabel,
                    style: const TextStyle(
                      color: Color(0xFFCDE8BD),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  detail('Brand', warranty.brand),
                  detail('Category', warranty.category),
                  detail('Serial Number', warranty.serialNumber),
                  detail('Shop', warranty.shopName),
                  detail(
                    'Purchase Price',
                    'Rs. ${money.format(warranty.purchasePrice)}',
                  ),
                  detail(
                    'Purchase Date',
                    date.format(warranty.purchaseDate),
                  ),
                  detail(
                    'Expiry Date',
                    date.format(warranty.expiryDate),
                  ),
                  detail(
                    'Remaining Days',
                    warranty.remainingDays < 0
                        ? 'Expired'
                        : '${warranty.remainingDays} days',
                  ),
                  detail(
                    'Reminder',
                    warranty.reminderEnabled ? 'Enabled' : 'Disabled',
                  ),
                  detail('Notes', warranty.notes),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (warranty.hasDocument)
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: green,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => openDocument(context),
                icon: const Icon(Icons.description_outlined),
                label: const Text('View Warranty Document'),
              )
            else
              const Center(
                child: Text('No warranty document uploaded'),
              ),
            TextButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Back to Warranties'),
            ),
          ],
        ),
      ),
    );
  }
}
