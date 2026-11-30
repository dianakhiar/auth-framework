import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:excel/excel.dart';

import 'firestore_helper.dart';

class FirestoreService {
  /// ================= BARANG =================

  static Stream<QuerySnapshot<Map<String, dynamic>>> getBarang() {
    return FirestoreHelper.collection(
      'barang',
    ).orderBy('createdAt', descending: true).snapshots();
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> getPenyerahanKonveksi() {
    return FirestoreHelper.collection(
      'barang_keluar',
    ).orderBy('waktu', descending: true).snapshots();
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> getKategoriBarang() {
    return FirestoreHelper.collection(
      'kategori_barang',
    ).orderBy('nama').snapshots();
  }

  static Future<void> tambahKategoriBarang(String nama) async {
    await FirestoreHelper.collection(
      'kategori_barang',
    ).add({'nama': nama.trim(), 'createdAt': Timestamp.now()});
  }

  static Future<void> updateKategoriBarang({
    required String kategoriId,
    required String nama,
  }) async {
    await FirestoreHelper.doc(
      'kategori_barang',
      kategoriId,
    ).update({'nama': nama.trim()});
  }

  static Future<void> hapusKategoriBarang(String kategoriId) async {
    await FirestoreHelper.doc('kategori_barang', kategoriId).delete();
  }

  static Future<void> tambahBarang({
    required String nama,
    required String namaBarang,
    required int stok,
    required String satuan,
    required String kategori,
  }) async {
    await FirestoreHelper.collection('barang').add({
      'nama': nama,
      'nama_barang': namaBarang,
      'stok': stok,
      'satuan': satuan,
      'kategori': kategori,
      'createdAt': Timestamp.now(),
    });
  }

  static Future<void> updateStokBarang(String barangId, int perubahan) async {
    await FirestoreHelper.doc(
      'barang',
      barangId,
    ).update({'stok': FieldValue.increment(perubahan)});
  }

  static Future<void> hapusBarang(String barangId) async {
    await FirestoreHelper.doc('barang', barangId).delete();
  }

  /// ================= BARANG MASUK =================
  static Future<void> barangMasuk({
    required String barangId,
    required int jumlah,
    required String namaBarang,
    required String satuan,
    required String keterangan,
    required DateTime waktu,
  }) async {
    final user = FirebaseAuth.instance.currentUser!;
    final barangRef = FirestoreHelper.doc('barang', barangId);

    await FirebaseFirestore.instance.runTransaction((tx) async {
      final snap = await tx.get(barangRef);
      if (!snap.exists) throw Exception('Barang tidak ditemukan');
      final jumlahDalamSatuanBarang = FirestoreHelper.convertQuantity(
        jumlah,
        fromUnit: satuan,
        toUnit: snap.data()?['satuan'] ?? 'pcs',
      );

      // Update stok SAJA
      tx.update(barangRef, {
        'stok': FieldValue.increment(jumlahDalamSatuanBarang),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Log barang masuk
      tx.set(FirestoreHelper.collection('barang_masuk').doc(), {
        'barangId': barangId,
        'namaBarang': namaBarang,
        'jumlah': jumlah,
        'satuan': satuan,
        'keterangan': keterangan,
        'uid': user.uid,
        'email': user.email,
        'user': user.email ?? user.uid,
        'waktu': Timestamp.fromDate(waktu),
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  static Future<void> terimaHasilKonveksi({
    required String penyerahanId,
    required String namaBarangJadi,
    required int jumlah,
    required String satuan,
    required String kategori,
    required DateTime waktu,
  }) async {
    if (jumlah <= 0) {
      throw ArgumentError.value(jumlah, 'jumlah', 'Harus lebih dari 0');
    }

    final user = FirebaseAuth.instance.currentUser!;
    final penyerahanRef = FirestoreHelper.doc('barang_keluar', penyerahanId);
    final barangCollection = FirestoreHelper.collection('barang');
    final namaBarang = namaBarangJadi.trim();

    if (namaBarang.isEmpty) {
      throw ArgumentError.value(
        namaBarangJadi,
        'namaBarangJadi',
        'Tidak boleh kosong',
      );
    }

    final matchingName =
        await barangCollection
            .where('nama_barang', isEqualTo: namaBarang)
            .get();
    final matchingLegacyName =
        await barangCollection.where('namaBarang', isEqualTo: namaBarang).get();
    final matches =
        {
          for (final doc in matchingName.docs) doc.id: doc,
          for (final doc in matchingLegacyName.docs) doc.id: doc,
        }.values.toList();

    final matchingCategory =
        matches.where((doc) => doc.data()['kategori'] == kategori).toList();
    if (matchingCategory.length > 1) {
      throw Exception(
        'Ada lebih dari satu data barang bernama "$namaBarang" '
        'dengan kategori "$kategori". Rapikan data barang terlebih dahulu.',
      );
    }

    final canonicalBarangId =
        sha256.convert(utf8.encode(namaBarang.toLowerCase())).toString();
    late final DocumentReference<Map<String, dynamic>> barangRef;
    if (matchingCategory.isNotEmpty) {
      barangRef = matchingCategory.single.reference;
    } else if (matches.isEmpty) {
      barangRef = barangCollection.doc(canonicalBarangId);
    } else {
      barangRef = barangCollection.doc();
    }

    await FirebaseFirestore.instance.runTransaction((tx) async {
      final penyerahanSnap = await tx.get(penyerahanRef);
      if (!penyerahanSnap.exists) {
        throw Exception('Data penyerahan ke konveksi tidak ditemukan');
      }

      final barangSnap = await tx.get(barangRef);

      final penyerahan = penyerahanSnap.data()!;
      final barangMasukRef = FirestoreHelper.collection('barang_masuk').doc();
      final dataMasuk = <String, dynamic>{
        'barangId': barangRef.id,
        'namaBarang': namaBarang,
        'jumlah': jumlah,
        'satuan': satuan,
        'kategori': kategori,
        'keterangan': 'Hasil konveksi',
        'penyerahanId': penyerahanId,
        'bahanDiserahkan': penyerahan['namaBarang'] ?? '-',
        'jumlahBahanDiserahkan': penyerahan['jumlah'] ?? 0,
        'satuanBahanDiserahkan': penyerahan['satuan'] ?? '-',
        'konveksi': penyerahan['konveksi'] ?? '-',
        'uid': user.uid,
        'email': user.email,
        'user': user.email ?? user.uid,
        'waktu': Timestamp.fromDate(waktu),
        'createdAt': FieldValue.serverTimestamp(),
      };

      if (!barangSnap.exists) {
        tx.set(barangRef, {
          'nama': penyerahan['konveksi'] ?? '',
          'nama_barang': namaBarang,
          'stok': jumlah,
          'satuan': satuan,
          'kategori': kategori,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        final existing = barangSnap.data()!;
        final jumlahDalamSatuanBarang = FirestoreHelper.convertQuantity(
          jumlah,
          fromUnit: satuan,
          toUnit: existing['satuan'] as String? ?? 'pcs',
        );
        tx.update(barangRef, {
          'stok': FieldValue.increment(jumlahDalamSatuanBarang),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        dataMasuk['kategori'] = existing['kategori'] ?? kategori;
      }

      tx.set(barangMasukRef, dataMasuk);
    });
  }

  /// ================= LAPORAN =================

  static Stream<QuerySnapshot<Map<String, dynamic>>> laporanBarangMasuk(
    DateTime start,
    DateTime end,
  ) {
    return FirebaseFirestore.instance
        .collection('barang_masuk')
        .where('waktu', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('waktu', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .snapshots();
  }

  //=========== LAPORAN =================
  static Stream<QuerySnapshot> getLaporan(DateTime dari, DateTime sampai) {
    final start = Timestamp.fromDate(DateTime(dari.year, dari.month, dari.day));

    final end = Timestamp.fromDate(
      DateTime(sampai.year, sampai.month, sampai.day, 23, 59, 59),
    );

    return FirebaseFirestore.instance
        .collection('barang_masuk')
        .where('waktu', isGreaterThanOrEqualTo: start)
        .where('waktu', isLessThanOrEqualTo: end)
        .snapshots();
  }

  // ================= MENU KOMBINASI =================
  static Stream<QuerySnapshot> getMenuKombinasi() {
    return FirestoreHelper.collection(
      'menu_kombinasi',
    ).orderBy('createdAt', descending: true).snapshots();
  }

  // ================= KATEGORI MENU KOMBINASI =================
  static Stream<QuerySnapshot> getKategoriMenuKombinasi() {
    return FirestoreHelper.collection(
      'kategori_menu_kombinasi',
    ).orderBy('urutan', descending: false).snapshots();
  }

  static Future<void> tambahKategoriMenuKombinasi({
    required String nama,
    required List<String> pilihan,
    required int urutan,
  }) async {
    await FirestoreHelper.collection('kategori_menu_kombinasi').add({
      'nama': nama,
      'pilihan': pilihan,
      'urutan': urutan,
      'createdAt': Timestamp.now(),
    });
  }

  static Future<void> updateKategoriMenuKombinasi({
    required String kategoriId,
    required String nama,
    required List<String> pilihan,
    required int urutan,
  }) async {
    await FirestoreHelper.collection('kategori_menu_kombinasi')
        .doc(kategoriId)
        .update({'nama': nama, 'pilihan': pilihan, 'urutan': urutan});
  }

  static Future<void> hapusKategoriMenuKombinasi({
    required String kategoriId,
  }) async {
    await FirestoreHelper.collection(
      'kategori_menu_kombinasi',
    ).doc(kategoriId).delete();
  }

  // ================= MENU KOMBINASI =================
  static Future<void> tambahMenuKombinasi({
    required String nama,
    required String deskripsi,
    required List<Map<String, dynamic>> ingredients,
    required Map<String, String> kolom,
  }) async {
    await FirestoreHelper.collection('menu_kombinasi').add({
      'nama': nama,
      'deskripsi': deskripsi,
      'ingredients': ingredients,
      'kolom': kolom,
      'createdAt': Timestamp.now(),
    });
  }

  static Future<void> updateMenuKombinasi({
    required String menuId,
    required String nama,
    required String deskripsi,
    required List<Map<String, dynamic>> ingredients,
    required Map<String, String> kolom,
  }) async {
    await FirestoreHelper.collection('menu_kombinasi').doc(menuId).update({
      'nama': nama,
      'deskripsi': deskripsi,
      'ingredients': ingredients,
      'kolom': kolom,
    });
  }

  static Future<void> hapusMenuKombinasi({required String menuId}) async {
    await FirestoreHelper.collection('menu_kombinasi').doc(menuId).delete();
  }

  /// ================= IMPORT EXCEL =================

  static Future<Map<String, dynamic>> importStokDariExcel(
    Uint8List bytes,
  ) async {
    final excel = Excel.decodeBytes(bytes);
    if (excel.tables.isEmpty) {
      throw Exception('Sheet Excel kosong');
    }
    final sheet = excel.tables.values.first;

    final barangCol = FirestoreHelper.collection('barang');
    final batch = FirestoreHelper.batch();

    final snapshot = await barangCol.get();
    final Map<String, DocumentSnapshot> existing = {
      for (var d in snapshot.docs) d['nama'].toString().toLowerCase(): d,
    };

    int berhasil = 0;
    int gagal = 0;
    final List<String> errors = [];

    for (int i = 1; i < sheet.rows.length; i++) {
      try {
        final row = sheet.rows[i];

        final nama = row[0]?.value?.toString().trim();
        final stok = int.tryParse(row[1]?.value?.toString() ?? '');
        final satuan = row[2]?.value?.toString() ?? 'pcs';
        final kategori = row[3]?.value?.toString() ?? 'Lainnya';

        if (nama == null || stok == null) {
          throw Exception('Data tidak valid');
        }

        final key = nama.toLowerCase();

        if (existing.containsKey(key)) {
          batch.update(existing[key]!.reference, {
            'stok': stok,
            'satuan': satuan,
            'kategori': kategori,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } else {
          batch.set(barangCol.doc(), {
            'nama': nama,
            'stok': stok,
            'satuan': satuan,
            'kategori': kategori,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }

        berhasil++;
      } catch (e) {
        gagal++;
        errors.add('Baris ${i + 1}: $e');
      }
    }

    await batch.commit();

    return {'berhasil': berhasil, 'gagal': gagal, 'errors': errors};
  }

  static Future<void> updateBarangKategori(
    String barangId,
    String kategoriBaru,
  ) async {
    await FirestoreHelper.doc('barang', barangId).update({
      'kategori': kategoriBaru,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// ================= BARANG KELUAR =================
  /// Mencatat penyerahan barang ke konveksi tanpa mengubah stok gudang.
  static Future<void> barangKeluar({
    String? barangId,
    required String namaBarang,
    required int jumlah,
    required String satuan,
    required String konveksi,
    required Timestamp waktu,
  }) async {
    if (jumlah <= 0) {
      throw ArgumentError.value(jumlah, 'jumlah', 'Harus lebih dari 0');
    }
    if (konveksi.trim().isEmpty) {
      throw ArgumentError.value(konveksi, 'konveksi', 'Tidak boleh kosong');
    }
    if (namaBarang.trim().isEmpty) {
      throw ArgumentError.value(namaBarang, 'namaBarang', 'Tidak boleh kosong');
    }

    final keluarRef = FirestoreHelper.collection('barang_keluar').doc();

    await FirebaseFirestore.instance.runTransaction((tx) async {
      if (barangId != null) {
        final barangRef = FirestoreHelper.doc('barang', barangId);
        final snap = await tx.get(barangRef);
        if (!snap.exists) {
          throw Exception('Barang tidak ditemukan');
        }
      }

      tx.set(keluarRef, {
        if (barangId != null) 'barangId': barangId,
        'namaBarang': namaBarang,
        'jumlah': jumlah,
        'satuan': satuan,
        'konveksi': konveksi.trim(),
        'user': FirebaseAuth.instance.currentUser?.email ?? 'unknown',
        'waktu': waktu,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
