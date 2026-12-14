import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';

import '../models/warranty_model.dart';

class WarrantyService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  String get uid {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw StateError('Please login first');
    }

    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _collection =>
      _db.collection('users').doc(uid).collection('warranties');

  String newId() => _collection.doc().id;

  Stream<List<WarrantyModel>> watchWarranties() {
    return _collection.orderBy('createdAt', descending: true).snapshots().map(
        (snapshot) => snapshot.docs.map(WarrantyModel.fromFirestore).toList());
  }

  Future<void> saveWarranty(WarrantyModel warranty) async {
    await _collection.doc(warranty.id).set(warranty.toFirestore());
  }

  Future<void> deleteWarranty(String id) async {
    await _collection.doc(id).delete();
  }

  Future<String> uploadDocument(
    String warrantyId,
    PlatformFile file,
  ) async {
    final extension = file.extension?.toLowerCase();

    const allowed = ['pdf', 'jpg', 'jpeg', 'png'];

    if (!allowed.contains(extension)) {
      throw Exception('Only PDF, JPG and PNG files are allowed');
    }

    if ((await file.xFile.length()) > 5 * 1024 * 1024) {
      throw Exception('Maximum file size is 5 MB');
    }

    final bytes = await file.xFile.readAsBytes();

    if (bytes.isEmpty) {
      throw Exception('Unable to read selected file');
    }

    final contentType = extension == 'pdf'
        ? 'application/pdf'
        : extension == 'png'
            ? 'image/png'
            : 'image/jpeg';

    final ref = _storage.ref().child(
          'users/$uid/warranties/$warrantyId/'
          '${DateTime.now().microsecondsSinceEpoch}.$extension',
        );

    await ref.putData(
      bytes,
      SettableMetadata(contentType: contentType),
    );

    return ref.getDownloadURL();
  }

  Future<void> deleteDocument(String url) async {
    if (url.isEmpty) return;

    final ref = _storage.refFromURL(url);

    if (!ref.fullPath.startsWith('users/$uid/warranties/')) {
      throw StateError('Invalid document path');
    }

    await ref.delete();
  }
}
