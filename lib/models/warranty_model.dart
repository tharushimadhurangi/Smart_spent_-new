import 'package:cloud_firestore/cloud_firestore.dart';

enum WarrantyStatus {
  active,
  expiringSoon,
  expired,
}

class WarrantyModel {
  final String id;
  final String productName;
  final String brand;
  final String category;
  final String serialNumber;
  final String shopName;
  final double purchasePrice;
  final DateTime purchaseDate;
  final DateTime expiryDate;
  final String documentUrl;
  final String documentName;
  final bool reminderEnabled;
  final String notes;
  final DateTime createdAt;

  const WarrantyModel({
    required this.id,
    required this.productName,
    required this.purchaseDate,
    required this.expiryDate,
    required this.createdAt,
    this.brand = '',
    this.category = 'Other',
    this.serialNumber = '',
    this.shopName = '',
    this.purchasePrice = 0.0,
    this.documentUrl = '',
    this.documentName = '',
    this.reminderEnabled = true,
    this.notes = '',
  });

  int get remainingDays {
    final now = DateTime.now();

    final today = DateTime.utc(
      now.year,
      now.month,
      now.day,
    );

    final expiry = DateTime.utc(
      expiryDate.year,
      expiryDate.month,
      expiryDate.day,
    );

    return expiry.difference(today).inDays;
  }

  WarrantyStatus get status {
    if (remainingDays < 0) {
      return WarrantyStatus.expired;
    }

    if (remainingDays <= 30) {
      return WarrantyStatus.expiringSoon;
    }

    return WarrantyStatus.active;
  }

  String get statusLabel {
    switch (status) {
      case WarrantyStatus.active:
        return 'Active';

      case WarrantyStatus.expiringSoon:
        return 'Expiring Soon';

      case WarrantyStatus.expired:
        return 'Expired';
    }
  }

  double get progress {
    final purchase = DateTime.utc(
      purchaseDate.year,
      purchaseDate.month,
      purchaseDate.day,
    );

    final expiry = DateTime.utc(
      expiryDate.year,
      expiryDate.month,
      expiryDate.day,
    );

    final totalDays = expiry.difference(purchase).inDays;

    if (totalDays <= 0) return 0.0;

    return (remainingDays / totalDays).clamp(0.0, 1.0).toDouble();
  }

  bool get hasDocument => documentUrl.isNotEmpty;

  bool get shouldRemind =>
      reminderEnabled && remainingDays >= 0 && remainingDays <= 30;

  Map<String, dynamic> toFirestore() {
    return {
      'productName': productName,
      'brand': brand,
      'category': category,
      'serialNumber': serialNumber,
      'shopName': shopName,
      'purchasePrice': purchasePrice,
      'purchaseDate': Timestamp.fromDate(purchaseDate),
      'expiryDate': Timestamp.fromDate(expiryDate),
      'documentUrl': documentUrl,
      'documentName': documentName,
      'reminderEnabled': reminderEnabled,
      'notes': notes,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory WarrantyModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();

    if (data == null) {
      throw StateError('Warranty document does not exist');
    }

    return WarrantyModel(
      id: doc.id,
      productName: data['productName'] as String? ?? '',
      brand: data['brand'] as String? ?? '',
      category: data['category'] as String? ?? 'Other',
      serialNumber: data['serialNumber'] as String? ?? '',
      shopName: data['shopName'] as String? ?? '',
      purchasePrice: (data['purchasePrice'] as num?)?.toDouble() ?? 0.0,
      purchaseDate: (data['purchaseDate'] as Timestamp).toDate(),
      expiryDate: (data['expiryDate'] as Timestamp).toDate(),
      documentUrl: data['documentUrl'] as String? ?? '',
      documentName: data['documentName'] as String? ?? '',
      reminderEnabled: data['reminderEnabled'] as bool? ?? true,
      notes: data['notes'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
