import 'package:flutter_test/flutter_test.dart';
import 'package:gudang_lagrosir/models/barang.dart';
import 'package:gudang_lagrosir/services/firestore_helper.dart';

void main() {
  test('Barang serializes the product name using nama_barang', () {
    final barang = Barang(id: 'barang-1', namaBarang: 'Celana', stok: 5);

    expect(barang.toMap(), {'nama_barang': 'Celana', 'stok': 5});
  });

  group('FirestoreHelper.convertQuantity', () {
    test('converts kodi to pcs', () {
      expect(
        FirestoreHelper.convertQuantity(1, fromUnit: 'kodi', toUnit: 'pcs'),
        20,
      );
    });

    test('converts pcs to kodi, including fractional quantities', () {
      expect(
        FirestoreHelper.convertQuantity(40, fromUnit: 'pcs', toUnit: 'kodi'),
        2,
      );
      expect(
        FirestoreHelper.convertQuantity(1, fromUnit: 'pcs', toUnit: 'kodi'),
        0.05,
      );
    });

    test('keeps quantity unchanged when units match', () {
      expect(
        FirestoreHelper.convertQuantity(3, fromUnit: 'kodi', toUnit: 'kodi'),
        3,
      );
    });
  });
}
