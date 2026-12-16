import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/warranty_model.dart';
import '../services/warranty_service.dart';
import '../screens/warranties/warranty_form_screen.dart';
import '../screens/warranties/warranty_details_screen.dart';

class WarrantiesTab extends StatefulWidget {
  const WarrantiesTab({super.key});

  @override
  State<WarrantiesTab> createState() => _WarrantiesTabState();
}

class _WarrantiesTabState extends State<WarrantiesTab> {
  final service = WarrantyService();
  final searchController = TextEditingController();

  late final Stream<List<WarrantyModel>> warrantyStream;

  static const green = Color(0xFF65AD42);
  static const darkGreen = Color(0xFF24492F);
  static const orange = Color(0xFFE5A334);
  static const red = Color(0xFFEF6464);

  String selectedFilter = 'All';
  String search = '';

  final filters = [
    'All',
    'Active',
    'Expiring Soon',
    'Expired',
  ];

  @override
  void initState() {
    super.initState();
    warrantyStream = service.watchWarranties();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Color statusColor(WarrantyModel item) {
    switch (item.status) {
      case WarrantyStatus.active:
        return green;
      case WarrantyStatus.expiringSoon:
        return orange;
      case WarrantyStatus.expired:
        return red;
    }
  }

  IconData categoryIcon(String category) {
    switch (category) {
      case 'Mobile Phones':
        return Icons.smartphone;
      case 'Computers':
        return Icons.laptop_mac;
      case 'Electronics':
        return Icons.devices;
      case 'Home Appliances':
        return Icons.kitchen;
      case 'Vehicles':
        return Icons.directions_car;
      case 'Furniture':
        return Icons.chair_outlined;
      default:
        return Icons.inventory_2_outlined;
    }
  }

  void message(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> openForm([WarrantyModel? item]) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => WarrantyFormScreen(warranty: item),
      ),
    );

    if (result == true) {
      message(item == null
          ? 'Warranty added successfully'
          : 'Warranty updated successfully');
    }
  }

  Future<void> deleteItem(WarrantyModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Warranty?'),
        content: Text(
          'Are you sure you want to delete ${item.productName}?',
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
              style: TextStyle(color: red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await service.deleteWarranty(item.id);

      if (item.hasDocument) {
        try {
          await service.deleteDocument(item.documentUrl);
        } catch (_) {
          message('Warranty deleted; document cleanup failed');
          return;
        }
      }

      message('Warranty deleted successfully');
    } catch (e) {
      message('Unable to delete warranty: $e');
    }
  }

  Widget metric(String label, int count, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            '$count',
            style: TextStyle(
              color: color,
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget summary(List<WarrantyModel> items) {
    final active = items
        .where(
          (e) => e.status == WarrantyStatus.active,
        )
        .length;

    final expiring = items
        .where(
          (e) => e.status == WarrantyStatus.expiringSoon,
        )
        .length;

    final expired = items
        .where(
          (e) => e.status == WarrantyStatus.expired,
        )
        .length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [darkGreen, Color(0xFF477A3C)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Text(
                'Warranty Protection',
                style: TextStyle(color: Colors.white70),
              ),
              Spacer(),
              Icon(
                Icons.verified_user_outlined,
                color: Colors.white,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '${items.length} Products',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Manage and protect your purchases',
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 20),
          const Divider(color: Colors.white24),
          const SizedBox(height: 12),
          Row(
            children: [
              metric('Active', active, Colors.white),
              metric('Expiring Soon', expiring, Colors.amber),
              metric('Expired', expired, Colors.redAccent),
            ],
          ),
        ],
      ),
    );
  }

  Widget reminderCard(List<WarrantyModel> items) {
    final reminders = items.where((e) => e.shouldRemind).toList();

    if (reminders.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      color: orange.withValues(alpha: 0.12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(
              Icons.notifications_active_outlined,
              color: orange,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '${reminders.length} warranties expiring '
                'within 30 days',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget warrantyCard(WarrantyModel item) {
    final color = statusColor(item);

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: green.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(
                    categoryIcon(item.category),
                    color: green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.productName,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(item.category),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      openForm(item);
                    } else if (value == 'delete') {
                      deleteItem(item);
                    } else if (value == 'view') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => WarrantyDetailsScreen(
                            warranty: item,
                          ),
                        ),
                      );
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'view',
                      child: Text('View Details'),
                    ),
                    PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit Warranty'),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete Warranty'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.statusLabel,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  item.remainingDays < 0
                      ? 'Expired'
                      : '${item.remainingDays} days left',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: item.progress,
                minHeight: 8,
                color: color,
                backgroundColor: color.withValues(alpha: 0.12),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Expires: ${DateFormat('dd MMM yyyy').format(item.expiryDate)}',
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              children: [
                TextButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => WarrantyDetailsScreen(
                          warranty: item,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.description_outlined),
                  label: Text(
                    item.hasDocument ? 'View Document' : 'Details',
                  ),
                ),
                IconButton(
                  tooltip: 'Edit Warranty',
                  onPressed: () => openForm(item),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Delete Warranty',
                  onPressed: () => deleteItem(item),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: red,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: green,
        foregroundColor: Colors.white,
        onPressed: () => openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add Warranty'),
      ),
      body: SafeArea(
        child: StreamBuilder<List<WarrantyModel>>(
          stream: warrantyStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(
                child: Text('Unable to load warranties'),
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            final items = snapshot.data ?? [];

            final visible = items.where((item) {
              final matchesFilter =
                  selectedFilter == 'All' || item.statusLabel == selectedFilter;

              final query = search.toLowerCase().trim();

              final matchesSearch =
                  item.productName.toLowerCase().contains(query) ||
                      item.brand.toLowerCase().contains(query) ||
                      item.category.toLowerCase().contains(query) ||
                      item.serialNumber.toLowerCase().contains(query);

              return matchesFilter && matchesSearch;
            }).toList();

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              children: [
                const Text(
                  'My Warranties',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                const Text('Track your product warranties'),
                const SizedBox(height: 20),
                summary(items),
                const SizedBox(height: 12),
                reminderCard(items),
                const SizedBox(height: 16),
                TextField(
                  controller: searchController,
                  onChanged: (value) {
                    setState(() => search = value);
                  },
                  decoration: InputDecoration(
                    hintText: 'Search warranties...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: search.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              searchController.clear();
                              setState(() => search = '');
                            },
                            icon: const Icon(Icons.close),
                          ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: filters.map((filter) {
                    return ChoiceChip(
                      label: Text(filter),
                      selected: selectedFilter == filter,
                      selectedColor: green.withValues(alpha: 0.25),
                      onSelected: (_) {
                        setState(() => selectedFilter = filter);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                if (visible.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(35),
                    child: Column(
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          size: 55,
                          color: green,
                        ),
                        SizedBox(height: 15),
                        Text('No warranties found'),
                      ],
                    ),
                  )
                else
                  ...visible.map(warrantyCard),
              ],
            );
          },
        ),
      ),
    );
  }
}
