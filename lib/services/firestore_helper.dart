import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreHelper {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const Map<String, int> _piecesPerUnit = {'pcs': 1, 'kodi': 20};

  static num convertQuantity(
    num quantity, {
    required String fromUnit,
    required String toUnit,
  }) {
    final fromFactor = _piecesPerUnit[fromUnit.trim().toLowerCase()];
    final toFactor = _piecesPerUnit[toUnit.trim().toLowerCase()];
    if (fromFactor == null) {
      throw ArgumentError.value(fromUnit, 'fromUnit', 'Satuan tidak dikenal');
    }
    if (toFactor == null) {
      throw ArgumentError.value(toUnit, 'toUnit', 'Satuan tidak dikenal');
    }
    if (fromFactor == toFactor) return quantity;

    final converted = quantity * fromFactor / toFactor;
    return converted == converted.roundToDouble()
        ? converted.toInt()
        : converted;
  }

  static CollectionReference<Map<String, dynamic>> collection(
    String collectionName,
  ) {
    return _db.collection(collectionName);
  }

  static DocumentReference<Map<String, dynamic>> doc(
    String collectionName,
    String docId,
  ) {
    return collection(collectionName).doc(docId);
  }

  static WriteBatch batch() {
    return _db.batch();
  }

  static bool get isReady => true;
}
