
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import '../providers/transaction_provider.dart';

class WarrantiesTab extends StatefulWidget {
  const WarrantiesTab({super.key});

  @override
  State<WarrantiesTab> createState() => _WarrantiesTabState();
}

class _WarrantiesTabState extends State<WarrantiesTab> {
  final TextEditingController searchController =
      TextEditingController();

  String selectedFilter = 'All';

  final Color primaryColor = const Color(0xFF7C4DFF);

  CollectionReference<Map<String, dynamic>> get warrantyRef {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('warranties');
  }

  DateTime parseDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.now();
  }

  String formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String warrantyStatus(DateTime expiry) {
    final now = DateTime.now();

    final today = DateTime(now.year, now.month, now.day);
    final endDate = DateTime(
      expiry.year,
      expiry.month,
      expiry.day,
    );

    final difference = endDate.difference(today).inDays;

    if (difference < 0) return 'Expired';
    if (difference <= 30) return 'Expiring Soon';

    return 'Active';
  }

  Color getStatusColor(String status) {
    switch (status) {
      case 'Active':
        return Colors.green;
      case 'Expiring Soon':
        return Colors.orange;
      default:
        return Colors.red;
    }
  }

  String _lastWarrantySyncSignature = '';

  void _scheduleWarrantyNotificationSync(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final entries = docs.map((doc) {
      final data = doc.data();
      final expiry = parseDate(data['expiryDate']);
      return <String, dynamic>{
        'id': doc.id,
        'productName': (data['productName'] ?? 'Product').toString(),
        'expiryDate': expiry,
      };
    }).toList();

    final signature = entries
        .map((e) => '${e['id']}:${e['productName']}:${e['expiryDate']}')
        .join('|');
    if (signature == _lastWarrantySyncSignature) return;
    _lastWarrantySyncSignature = signature;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        Provider.of<TransactionProvider>(
          context,
          listen: false,
        ).syncWarrantyNotifications(entries);
      } catch (_) {
        // Safe fallback if TransactionProvider is absent.
      }
    });
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Widget summaryCard(
    String title,
    int count,
    IconData icon,
    Color color,
  ) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.dividerColor.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 11,
                    color: theme.textTheme.bodyMedium?.color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget warrantyCard(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final item = doc.data();
    final theme = Theme.of(context);

    final expiry = parseDate(item['expiryDate']);
    final status = warrantyStatus(expiry);
    final color = getStatusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.dividerColor.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 60,
            width: 60,
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.verified_user_outlined,
              color: primaryColor,
              size: 30,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['productName'] ?? 'Product',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  'Brand: ${item['brand'] ?? '-'}',
                  style: theme.textTheme.bodyMedium,
                ),

                const SizedBox(height: 4),

                Text(
                  'Serial No: ${item['serialNumber'] ?? '-'}',
                  style: theme.textTheme.bodySmall,
                ),

                const SizedBox(height: 8),

                Text(
                  'Purchased: ${formatDate(parseDate(item['purchaseDate']))}',
                  style: theme.textTheme.bodySmall,
                ),

                const SizedBox(height: 4),

                Text(
                  'Expires: ${formatDate(expiry)}',
                  style: theme.textTheme.bodySmall,
                ),

                const SizedBox(height: 8),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') {
                showWarrantyForm(doc: doc);
              }

              if (value == 'delete') {
                deleteWarranty(doc.id);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined),
                    SizedBox(width: 8),
                    Text('Edit'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Delete'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> deleteWarranty(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Warranty'),
        content: const Text(
          'Do you want to delete this warranty?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await warrantyRef.doc(id).delete();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Warranty deleted successfully'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
    }
  }

  Future<void> showWarrantyForm({
    QueryDocumentSnapshot<Map<String, dynamic>>? doc,
  }) async {
    final editing = doc != null;
    final data = doc?.data();

    final productController = TextEditingController(
      text: data?['productName'] ?? '',
    );

    final brandController = TextEditingController(
      text: data?['brand'] ?? '',
    );

    final serialController = TextEditingController(
      text: data?['serialNumber'] ?? '',
    );

    final providerController = TextEditingController(
      text: data?['provider'] ?? '',
    );

    final notesController = TextEditingController(
      text: data?['notes'] ?? '',
    );

    DateTime purchaseDate = data != null
        ? parseDate(data['purchaseDate'])
        : DateTime.now();

    DateTime expiryDate = data != null
        ? parseDate(data['expiryDate'])
        : DateTime.now().add(const Duration(days: 365));

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                editing ? 'Edit Warranty' : 'Add Warranty',
              ),

              content: SizedBox(
                width: 450,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: productController,
                        decoration: const InputDecoration(
                          labelText: 'Product Name *',
                          prefixIcon: Icon(Icons.devices),
                        ),
                      ),

                      const SizedBox(height: 12),

                      TextField(
                        controller: brandController,
                        decoration: const InputDecoration(
                          labelText: 'Brand *',
                          prefixIcon: Icon(Icons.business),
                        ),
                      ),

                      const SizedBox(height: 12),

                      TextField(
                        controller: serialController,
                        decoration: const InputDecoration(
                          labelText: 'Serial Number',
                          prefixIcon: Icon(Icons.numbers),
                        ),
                      ),

                      const SizedBox(height: 12),

                      TextField(
                        controller: providerController,
                        decoration: const InputDecoration(
                          labelText: 'Warranty Provider',
                          prefixIcon: Icon(Icons.store),
                        ),
                      ),

                      const SizedBox(height: 12),

                      TextField(
                        controller: notesController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Notes',
                          prefixIcon: Icon(Icons.notes),
                        ),
                      ),

                      const SizedBox(height: 15),

                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.calendar_month),
                        title: const Text('Purchase Date'),
                        subtitle: Text(formatDate(purchaseDate)),
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: purchaseDate,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          );

                          if (date != null) {
                            setDialogState(() {
                              purchaseDate = date;
                            });
                          }
                        },
                      ),

                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.event),
                        title: const Text('Expiry Date'),
                        subtitle: Text(formatDate(expiryDate)),
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: expiryDate,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          );

                          if (date != null) {
                            setDialogState(() {
                              expiryDate = date;
                            });
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),

              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    if (productController.text.trim().isEmpty ||
                        brandController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Product Name and Brand are required',
                          ),
                        ),
                      );
                      return;
                    }

                    if (expiryDate.isBefore(purchaseDate)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Expiry date cannot be before purchase date',
                          ),
                        ),
                      );
                      return;
                    }

                    final warrantyData = {
                      'productName': productController.text.trim(),
                      'brand': brandController.text.trim(),
                      'serialNumber': serialController.text.trim(),
                      'provider': providerController.text.trim(),
                      'notes': notesController.text.trim(),
                      'purchaseDate': Timestamp.fromDate(purchaseDate),
                      'expiryDate': Timestamp.fromDate(expiryDate),
                      'updatedAt': FieldValue.serverTimestamp(),
                    };

                    try {
                      if (editing) {
                        await warrantyRef.doc(doc.id).update(warrantyData);
                      } else {
                        await warrantyRef.add({
                          ...warrantyData,
                          'createdAt': FieldValue.serverTimestamp(),
                        });
                      }

                      if (!dialogContext.mounted) return;

                      Navigator.pop(dialogContext);

                      if (!mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            editing
                                ? 'Warranty updated successfully'
                                : 'Warranty saved successfully',
                          ),
                        ),
                      );
                    } catch (e) {
                      if (!mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Save failed: $e')),
                      );
                    }
                  },
                  child: Text(editing ? 'Update' : 'Save'),
                ),
              ],
            );
          },
        );
      },
    );

    productController.dispose();
    brandController.dispose();
    serialController.dispose();
    providerController.dispose();
    notesController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Center(
        child: Text('Please login to view your warranties'),
      );
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,

      appBar: AppBar(
        title: const Text(
          'Warranties',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showWarrantyForm(),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Warranty'),
      ),

      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: warrantyRef
            .orderBy('createdAt', descending: true)
            .snapshots(),

        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Error loading warranties:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(
                color: primaryColor,
              ),
            );
          }

          final all = snapshot.data?.docs ?? [];
          _scheduleWarrantyNotificationSync(all);

          final active = all.where(
            (doc) => warrantyStatus(
              parseDate(doc.data()['expiryDate']),
            ) == 'Active',
          ).length;

          final expiring = all.where(
            (doc) => warrantyStatus(
              parseDate(doc.data()['expiryDate']),
            ) == 'Expiring Soon',
          ).length;

          final expired = all.where(
            (doc) => warrantyStatus(
              parseDate(doc.data()['expiryDate']),
            ) == 'Expired',
          ).length;

          final query = searchController.text.toLowerCase();

          final filtered = all.where((doc) {
            final item = doc.data();

            final status = warrantyStatus(
              parseDate(item['expiryDate']),
            );

            final matchesSearch =
                (item['productName'] ?? '')
                    .toString()
                    .toLowerCase()
                    .contains(query) ||
                (item['brand'] ?? '')
                    .toString()
                    .toLowerCase()
                    .contains(query) ||
                (item['serialNumber'] ?? '')
                    .toString()
                    .toLowerCase()
                    .contains(query);

            final matchesFilter =
                selectedFilter == 'All' ||
                selectedFilter == status;

            return matchesSearch && matchesFilter;
          }).toList();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Track and manage your product warranties',
                  style: theme.textTheme.bodyMedium,
                ),

                const SizedBox(height: 22),

                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.65,
                  children: [
                    summaryCard(
                      'Total Items',
                      all.length,
                      Icons.verified_user_outlined,
                      primaryColor,
                    ),
                    summaryCard(
                      'Active',
                      active,
                      Icons.check_circle_outline,
                      Colors.green,
                    ),
                    summaryCard(
                      'Expiring Soon',
                      expiring,
                      Icons.warning_amber_rounded,
                      Colors.orange,
                    ),
                    summaryCard(
                      'Expired',
                      expired,
                      Icons.event_busy,
                      Colors.red,
                    ),
                  ],
                ),

                const SizedBox(height: 25),

                TextField(
                  controller: searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search warranties...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: theme.cardColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                DropdownButtonFormField<String>(
                  initialValue: selectedFilter,
                  decoration: InputDecoration(
                    labelText: 'Filter Status',
                    filled: true,
                    fillColor: theme.cardColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'All',
                      child: Text('All Warranties'),
                    ),
                    DropdownMenuItem(
                      value: 'Active',
                      child: Text('Active'),
                    ),
                    DropdownMenuItem(
                      value: 'Expiring Soon',
                      child: Text('Expiring Soon'),
                    ),
                    DropdownMenuItem(
                      value: 'Expired',
                      child: Text('Expired'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        selectedFilter = value;
                      });
                    }
                  },
                ),

                const SizedBox(height: 25),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'My Warranties',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    Text('${filtered.length} items'),
                  ],
                ),

                const SizedBox(height: 15),

                if (filtered.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(35),
                      child: Column(
                        children: [
                          Icon(
                            Icons.verified_user_outlined,
                            size: 60,
                            color: primaryColor.withValues(alpha: 0.5),
                          ),
                          const SizedBox(height: 12),
                          const Text('No warranties found'),
                          const SizedBox(height: 6),
                          const Text(
                            'Tap Add Warranty to add your first item.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),

                ...filtered.map(warrantyCard),

                const SizedBox(height: 80),
              ],
            ),
          );
        },
      ),
    );
  }
}
