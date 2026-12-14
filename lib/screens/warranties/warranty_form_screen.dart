import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';

import '../../models/warranty_model.dart';
import '../../services/warranty_service.dart';

class WarrantyFormScreen extends StatefulWidget {
  final WarrantyModel? warranty;

  const WarrantyFormScreen({
    super.key,
    this.warranty,
  });

  @override
  State<WarrantyFormScreen> createState() => _WarrantyFormScreenState();
}

class _WarrantyFormScreenState extends State<WarrantyFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = WarrantyService();

  final _name = TextEditingController();
  final _brand = TextEditingController();
  final _serial = TextEditingController();
  final _shop = TextEditingController();
  final _price = TextEditingController();
  final _notes = TextEditingController();

  static const green = Color(0xFF65AD42);

  final categories = [
    'Electronics',
    'Mobile Phones',
    'Computers',
    'Home Appliances',
    'Furniture',
    'Vehicles',
    'Other',
  ];

  String category = 'Electronics';

  DateTime purchaseDate = DateUtils.dateOnly(DateTime.now());

  DateTime expiryDate = DateUtils.dateOnly(
    DateTime.now().add(const Duration(days: 365)),
  );

  bool reminderEnabled = true;
  bool saving = false;

  PlatformFile? selectedFile;

  @override
  void initState() {
    super.initState();

    final item = widget.warranty;

    if (item != null) {
      _name.text = item.productName;
      _brand.text = item.brand;
      _serial.text = item.serialNumber;
      _shop.text = item.shopName;
      _price.text = item.purchasePrice.toStringAsFixed(2);
      _notes.text = item.notes;

      category = categories.contains(item.category) ? item.category : 'Other';

      purchaseDate = item.purchaseDate;
      expiryDate = item.expiryDate;
      reminderEnabled = item.reminderEnabled;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _brand.dispose();
    _serial.dispose();
    _shop.dispose();
    _price.dispose();
    _notes.dispose();
    super.dispose();
  }

  void message(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> selectDate(bool purchase) async {
    final date = await showDatePicker(
      context: context,
      initialDate: purchase ? purchaseDate : expiryDate,
      firstDate: DateTime(1990),
      lastDate: DateTime(2100, 12, 31),
    );

    if (date == null || !mounted) return;

    setState(() {
      if (purchase) {
        purchaseDate = date;
      } else {
        expiryDate = date;
      }
    });
  }

  Future<void> pickDocument() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );

      if (result.isEmpty || !mounted) return;

      final file = result.single;

      if ((await file.xFile.length()) > 5 * 1024 * 1024) {
        message('Maximum file size is 5 MB');
        return;
      }

      if (!['pdf', 'jpg', 'jpeg', 'png']
          .contains(file.extension?.toLowerCase())) {
        message('Invalid file type');
        return;
      }

      setState(() => selectedFile = file);
    } catch (e) {
      message('Unable to select document');
    }
  }

  Future<void> save() async {
    if (saving) return;

    if (!_formKey.currentState!.validate()) return;

    if (expiryDate.isBefore(purchaseDate)) {
      message('Expiry date cannot be before purchase date');
      return;
    }

    if (purchaseDate.isAfter(
      DateUtils.dateOnly(DateTime.now()),
    )) {
      message('Purchase date cannot be in the future');
      return;
    }

    setState(() => saving = true);

    String uploadedUrl = '';
    bool saved = false;

    try {
      final existing = widget.warranty;
      final id = existing?.id ?? _service.newId();

      String documentUrl = existing?.documentUrl ?? '';
      String documentName = existing?.documentName ?? '';

      if (selectedFile != null) {
        uploadedUrl = await _service.uploadDocument(
          id,
          selectedFile!,
        );

        documentUrl = uploadedUrl;
        documentName = selectedFile!.name;
      }

      final warranty = WarrantyModel(
        id: id,
        productName: _name.text.trim(),
        brand: _brand.text.trim(),
        category: category,
        serialNumber: _serial.text.trim(),
        shopName: _shop.text.trim(),
        purchasePrice: double.tryParse(_price.text.trim()) ?? 0,
        purchaseDate: purchaseDate,
        expiryDate: expiryDate,
        documentUrl: documentUrl,
        documentName: documentName,
        reminderEnabled: reminderEnabled,
        notes: _notes.text.trim(),
        createdAt: existing?.createdAt ?? DateTime.now(),
      );

      await _service.saveWarranty(warranty);
      saved = true;

      if (uploadedUrl.isNotEmpty && existing != null && existing.hasDocument) {
        try {
          await _service.deleteDocument(existing.documentUrl);
        } catch (_) {
          message('Saved, but old document cleanup failed');
        }
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!saved && uploadedUrl.isNotEmpty) {
        try {
          await _service.deleteDocument(uploadedUrl);
        } catch (_) {}
      }

      message('Unable to save warranty: $e');
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  Widget field(
    String label,
    TextEditingController controller, {
    bool required = false,
    bool numeric = false,
    int lines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        enabled: !saving,
        maxLines: lines,
        keyboardType: numeric
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        validator: (value) {
          final text = value?.trim() ?? '';

          if (required && text.isEmpty) {
            return '$label is required';
          }

          if (numeric && text.isNotEmpty) {
            final number = double.tryParse(text);

            if (number == null || !number.isFinite || number <= 0) {
              return 'Enter a valid positive amount';
            }
          }

          return null;
        },
      ),
    );
  }

  Widget dateTile(String title, DateTime date, bool purchase) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.calendar_month, color: green),
        title: Text(title),
        subtitle: Text(DateFormat('dd MMM yyyy').format(date)),
        trailing: const Icon(Icons.edit_calendar),
        onTap: saving ? null : () => selectDate(purchase),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.warranty != null;

    return PopScope(
      canPop: !saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(editing ? 'Edit Warranty' : 'Add Warranty'),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  field('Product Name', _name, required: true),
                  field('Brand', _brand),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: InputDecoration(
                      labelText: 'Category',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    items: categories.map((item) {
                      return DropdownMenuItem(
                        value: item,
                        child: Text(item),
                      );
                    }).toList(),
                    onChanged: saving
                        ? null
                        : (value) {
                            if (value != null) {
                              setState(() => category = value);
                            }
                          },
                  ),
                  const SizedBox(height: 16),
                  field('Serial Number', _serial),
                  field('Shop Name', _shop),
                  field('Purchase Price (Rs.)', _price, numeric: true),
                  dateTile('Purchase Date', purchaseDate, true),
                  dateTile('Expiry Date', expiryDate, false),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: saving ? null : pickDocument,
                    icon: const Icon(Icons.upload_file),
                    label: const Text('Upload Warranty / Receipt'),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    selectedFile?.name ??
                        widget.warranty?.documentName ??
                        'PDF, JPG, PNG - Maximum 5 MB',
                    textAlign: TextAlign.center,
                  ),
                  SwitchListTile(
                    title: const Text('Expiry Reminder'),
                    subtitle: const Text('Show reminder within 30 days'),
                    value: reminderEnabled,
                    activeThumbColor: green,
                    onChanged: saving
                        ? null
                        : (value) {
                            setState(() => reminderEnabled = value);
                          },
                  ),
                  field('Notes', _notes, lines: 3),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(16),
                    ),
                    onPressed: saving ? null : save,
                    icon: saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(
                      saving
                          ? 'Saving...'
                          : editing
                              ? 'Update Warranty'
                              : 'Save Warranty',
                    ),
                  ),
                  TextButton(
                    onPressed: saving ? null : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
