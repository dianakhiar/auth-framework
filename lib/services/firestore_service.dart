import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:excel/excel.dart';

import 'firestore_helper.dart';

class FirestoreService {
  static const String kategoriBarangDefault = 'Celana';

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
    if (namaBarang.trim().isEmpty) {
      throw ArgumentError.value(namaBarang, 'namaBarang', 'Tidak boleh kosong');
    }
    if (stok < 0) {
      throw ArgumentError.value(stok, 'stok', 'Tidak boleh kurang dari 0');
    }

    await FirestoreHelper.collection('barang').add({
      'nama': nama.trim(),
      'nama_barang': namaBarang.trim(),
      'stok': stok,
      'satuan': satuan,
      'kategori':
          kategori.trim().isEmpty ? kategoriBarangDefault : kategori.trim(),
      'createdAt': Timestamp.now(),
    });
  }

  static Future<void> updateBarang({
    required String barangId,
    required String nama,
    required String namaBarang,
    required int stok,
    required String satuan,
    required String kategori,
    required String warna,
    required String ukuran,
    required String keterangan,
  }) async {
    if (namaBarang.trim().isEmpty) {
      throw ArgumentError.value(namaBarang, 'namaBarang', 'Tidak boleh kosong');
    }
    if (stok < 0) {
      throw ArgumentError.value(stok, 'stok', 'Tidak boleh kurang dari 0');
    }

    await FirestoreHelper.doc('barang', barangId).update({
      'nama': nama.trim(),
      'nama_barang': namaBarang.trim(),
      'stok': stok,
      'satuan': satuan.trim(),
      'kategori': kategori.trim(),
      'warna': warna.trim(),
      'ukuran': ukuran.trim(),
      'keterangan': keterangan.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> updateStokBarang(String barangId, int perubahan) async {
    await FirestoreHelper.doc(
      'barang',
      barangId,
    ).update({'stok': FieldValue.increment(perubahan)});
  }

  static Future<void> kurangiStokBarang({
    required String barangId,
    required int jumlah,
  }) async {
    if (jumlah <= 0) {
      throw ArgumentError.value(jumlah, 'jumlah', 'Harus lebih dari 0');
    }

    final barangRef = FirestoreHelper.doc('barang', barangId);
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final barang = await transaction.get(barangRef);
      if (!barang.exists) throw Exception('Barang tidak ditemukan');

      final stok = barang.data()?['stok'];
      if (stok is! num || stok < jumlah) {
        throw Exception('Jumlah pengurangan melebihi stok yang tersedia');
      }

      transaction.update(barangRef, {
        'stok': FieldValue.increment(-jumlah),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  static Future<void> updateKeteranganBarang({
    required String barangId,
    required String keterangan,
  }) async {
    await FirestoreHelper.doc('barang', barangId).update({
      'keterangan': keterangan.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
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
        'nama_barang': namaBarang,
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
    required int jumlahDiterima,
    required bool selesai,
    required String warna,
    required String keterangan,
    required DateTime waktu,
  }) async {
    if (jumlahDiterima <= 0) {
      throw ArgumentError.value(
        jumlahDiterima,
        'jumlahDiterima',
        'Harus lebih dari 0',
      );
    }
    if (warna.trim().isEmpty) {
      throw ArgumentError.value(warna, 'warna', 'Tidak boleh kosong');
    }

    final user = FirebaseAuth.instance.currentUser!;
    final penyerahanRef = FirestoreHelper.doc('barang_keluar', penyerahanId);
    final barangCollection = FirestoreHelper.collection('barang');
    final handoverSnapshot = await penyerahanRef.get();
    if (!handoverSnapshot.exists) {
      throw Exception('Data penyerahan ke konveksi tidak ditemukan');
    }

    final handover = handoverSnapshot.data()!;
    final namaBarang = (handover['nama_barang'] ?? '').toString().trim();
    final jumlah = handover['jumlah'];
    final satuan = (handover['satuan'] ?? 'pcs').toString();
    final ukuran = (handover['ukuran'] ?? '').toString().trim();
    if (namaBarang.isEmpty || jumlah is! num || jumlah <= 0) {
      throw Exception('Data nama barang atau jumlah penyerahan tidak valid');
    }

    Map<String, dynamic>? sourceBarang;
    final sourceBarangId = handover['barangId'] as String?;
    if (sourceBarangId != null) {
      final sourceSnapshot =
          await FirestoreHelper.doc('barang', sourceBarangId).get();
      final sourceData = sourceSnapshot.data();
      final sourceName = (sourceData?['nama_barang'] ?? '').toString().trim();
      if (sourceSnapshot.exists &&
          sourceName.toLowerCase() == namaBarang.toLowerCase()) {
        sourceBarang = sourceData;
      }
    }

    final currentName =
        await barangCollection
            .where('nama_barang', isEqualTo: namaBarang)
            .get();
    final legacyCamelName =
        await barangCollection.where('namaBarang', isEqualTo: namaBarang).get();
    final legacySpacedName =
        await barangCollection
            .where('nama barang', isEqualTo: namaBarang)
            .get();
    final namedItems =
        {
          for (final doc in currentName.docs) doc.id: doc,
          for (final doc in legacyCamelName.docs) doc.id: doc,
          for (final doc in legacySpacedName.docs) doc.id: doc,
        }.values.toList();
    final normalizedWarna = warna.trim().toLowerCase();
    final normalizedUkuran = ukuran.toLowerCase();
    final matchingVariants =
        namedItems.where((doc) {
          final data = doc.data();
          final storedName =
              (data['nama_barang'] ??
                      data['namaBarang'] ??
                      data['nama barang'] ??
                      '')
                  .toString()
                  .trim()
                  .toLowerCase();
          return storedName == namaBarang.toLowerCase() &&
              (data['warna'] ?? '').toString().trim().toLowerCase() ==
                  normalizedWarna &&
              (data['ukuran'] ?? '').toString().trim().toLowerCase() ==
                  normalizedUkuran;
        }).toList();
    matchingVariants.sort((a, b) => a.id.compareTo(b.id));
    final existingBarang =
        matchingVariants.isEmpty ? null : matchingVariants.first.data();
    final barangRef =
        matchingVariants.isEmpty
            ? barangCollection.doc(
              sha256
                  .convert(
                    utf8.encode(
                      '${namaBarang.toLowerCase()}|$normalizedWarna|$normalizedUkuran',
                    ),
                  )
                  .toString(),
            )
            : matchingVariants.first.reference;
    final targetBarangRef = barangRef;

    await FirebaseFirestore.instance.runTransaction((tx) async {
      final penyerahanSnap = await tx.get(penyerahanRef);
      if (!penyerahanSnap.exists) {
        throw Exception('Data penyerahan ke konveksi tidak ditemukan');
      }
      final currentHandover = penyerahanSnap.data()!;
      if (currentHandover['status'] == 'selesai' ||
          currentHandover['status'] == 'diterima') {
        throw Exception('Penyerahan ini sudah dicatat sebagai diterima');
      }
      final totalDiserahkan = currentHandover['jumlah'];
      final totalSebelumnya = (currentHandover['jumlahDiterima'] as num?) ?? 0;
      if (totalDiserahkan is! num ||
          totalSebelumnya + jumlahDiterima > totalDiserahkan) {
        throw Exception('Jumlah diterima melebihi sisa barang yang diserahkan.');
      }

      final variantSnapshots = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final variant in matchingVariants) {
        variantSnapshots.add(await tx.get(variant.reference));
      }
      final barangSnap =
          matchingVariants.isEmpty
              ? await tx.get(targetBarangRef)
              : variantSnapshots.first;
      final barangMasukRef = FirestoreHelper.collection('barang_masuk').doc();
      final kategori =
          (barangSnap.data()?['kategori'] ?? existingBarang?['kategori']) ??
          sourceBarang?['kategori'] ??
          'Belum dikategorikan';
      final dataMasuk = <String, dynamic>{
        'barangId': targetBarangRef.id,
        'nama_barang': namaBarang,
        'jumlah': jumlahDiterima,
        'satuan': satuan,
        'warna': warna.trim(),
        'ukuran': ukuran,
        'kategori': kategori,
        'keterangan': keterangan.trim(),
        'penyerahanId': penyerahanId,
        'bahanDiserahkan': namaBarang,
        'jumlahBahanDiserahkan': jumlah,
        'satuanBahanDiserahkan': satuan,
        'konveksi': currentHandover['konveksi'] ?? '-',
        'uid': user.uid,
        'email': user.email,
        'user': user.email ?? user.uid,
        'waktu': Timestamp.fromDate(waktu),
        'createdAt': FieldValue.serverTimestamp(),
      };

      if (!barangSnap.exists) {
        tx.set(targetBarangRef, {
          'nama': currentHandover['konveksi'] ?? '',
          'nama_barang': namaBarang,
          'stok': jumlahDiterima,
          'satuan': satuan,
          'warna': warna.trim(),
          'ukuran': ukuran,
          'kategori': kategori,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        final existing = barangSnap.data()!;
        final satuanStok = (existing['satuan'] as String?) ?? 'pcs';
        num stokGabungan = 0;
        for (final variantSnapshot in variantSnapshots) {
          if (!variantSnapshot.exists) continue;
          final variantData = variantSnapshot.data()!;
          final stokVarian = variantData['stok'];
          if (stokVarian is! num) {
            throw Exception(
              'Stok pada barang ${variantSnapshot.id} tidak valid.',
            );
          }
          stokGabungan += FirestoreHelper.convertQuantity(
            stokVarian,
            fromUnit: (variantData['satuan'] as String?) ?? 'pcs',
            toUnit: satuanStok,
          );
        }
        final jumlahDalamSatuanBarang = FirestoreHelper.convertQuantity(
          jumlahDiterima,
          fromUnit: satuan,
          toUnit: satuanStok,
        );
        tx.update(targetBarangRef, {
          'stok': stokGabungan + jumlahDalamSatuanBarang,
          'nama_barang': namaBarang,
          'warna': warna.trim(),
          'ukuran': ukuran,
          'namaBarang': FieldValue.delete(),
          'nama barang': FieldValue.delete(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        dataMasuk['kategori'] = existing['kategori'] ?? kategori;
        for (final duplicate in variantSnapshots.skip(1)) {
          if (duplicate.exists) tx.delete(duplicate.reference);
        }
      }

      tx.set(barangMasukRef, dataMasuk);
      final totalDiterima =
          (currentHandover['jumlahDiterima'] as num? ?? 0) + jumlahDiterima;
      tx.update(penyerahanRef, {
        'status': selesai ? 'selesai' : 'menunggu',
        'keterangan': keterangan.trim(),
        if (selesai) 'diterimaAt': Timestamp.fromDate(waktu),
        'lastDiterimaAt': Timestamp.fromDate(waktu),
        'jumlahDiterima': totalDiterima,
        'satuanDiterima': satuan,
      });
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
    final Map<String, DocumentSnapshot<Map<String, dynamic>>> existing = {
      for (final d in snapshot.docs)
        ((d.data()['nama_barang'] ?? '').toString().toLowerCase()): d,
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
        final kategori =
            row.length > 3 &&
                    row[3]?.value?.toString().trim().isNotEmpty == true
                ? row[3]!.value.toString().trim()
                : kategoriBarangDefault;

        if (nama == null || nama.isEmpty || stok == null || stok < 0) {
          throw Exception('Data tidak valid');
        }

        final key = nama.toLowerCase();

        if (existing.containsKey(key)) {
          batch.update(existing[key]!.reference, {
            'nama_barang': nama,
            'stok': stok,
            'satuan': satuan,
            'kategori': kategori,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } else {
          batch.set(barangCol.doc(), {
            'nama_barang': nama,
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

  /// Memperbarui data penyerahan ke konveksi yang sudah tersimpan.
  static Future<void> updatePenyerahanKonveksi({
    required String penyerahanId,
    required String namaBarang,
    required int jumlah,
    required String satuan,
    required String konveksi,
    required String ukuran,
    String keterangan = '',
  }) async {
    if (jumlah <= 0) throw ArgumentError.value(jumlah, 'jumlah', 'Harus lebih dari 0');
    if (konveksi.trim().isEmpty || namaBarang.trim().isEmpty || ukuran.trim().isEmpty) {
      throw ArgumentError('Nama konveksi, nama barang, dan ukuran wajib diisi.');
    }

    final ref = FirestoreHelper.doc('barang_keluar', penyerahanId);
    await FirebaseFirestore.instance.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) throw Exception('Data penyerahan tidak ditemukan.');
      final data = snap.data()!;
      final jumlahDiterima = (data['jumlahDiterima'] as num?) ?? 0;
      if (jumlahDiterima > 0 || data['status'] == 'selesai' || data['status'] == 'diterima') {
        throw Exception('Data tidak dapat diedit karena hasil konveksi sudah mulai diterima.');
      }
      tx.update(ref, {
        'riwayatRevisi': FieldValue.arrayUnion([
          {
            'nama_barang': data['nama_barang'] ?? data['namaBarang'] ?? '',
            'jumlah': data['jumlah'] ?? 0,
            'satuan': data['satuan'] ?? 'pcs',
            'konveksi': data['konveksi'] ?? '',
            'ukuran': data['ukuran'] ?? '',
            'keterangan': data['keterangan'] ?? '',
            'waktuAsli': data['waktu'] ?? Timestamp.now(),
            'direvisiPada': Timestamp.now(),
          },
        ]),
        'nama_barang': namaBarang.trim(),
        'jumlah': jumlah,
        'satuan': satuan,
        'konveksi': konveksi.trim(),
        'ukuran': ukuran.trim(),
        'keterangan': keterangan.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Membuat satu nomor penyerahan yang berisi beberapa item.
  /// Setiap item tetap menjadi dokumen terpisah agar penerimaan hasil konveksi
  /// dapat dicatat per item dengan alur lama yang sudah digunakan.
  static Future<void> barangKeluarBanyak({
    required String nomorPenyerahan,
    required String konveksi,
    required List<Map<String, dynamic>> items,
    required Timestamp waktu,
  }) async {
    if (konveksi.trim().isEmpty) {
      throw ArgumentError.value(konveksi, 'konveksi', 'Tidak boleh kosong');
    }
    if (items.isEmpty) {
      throw ArgumentError.value(items, 'items', 'Minimal satu barang harus diisi');
    }

    final collection = FirestoreHelper.collection('barang_keluar');
    final groupRef = collection.doc();
    final batch = FirebaseFirestore.instance.batch();
    final user = FirebaseAuth.instance.currentUser?.email ?? 'unknown';

    for (final item in items) {
      final namaBarang = (item['namaBarang'] ?? '').toString().trim();
      final jumlah = item['jumlah'];
      final satuan = (item['satuan'] ?? 'pcs').toString();
      final ukuran = (item['ukuran'] ?? '').toString().trim();
      if (namaBarang.isEmpty || jumlah is! int || jumlah <= 0 || ukuran.isEmpty) {
        throw ArgumentError('Setiap barang wajib memiliki nama, jumlah lebih dari 0, dan ukuran.');
      }

      final itemRef = collection.doc();
      batch.set(itemRef, {
        'grupPenyerahanId': groupRef.id,
        'nomorPenyerahan': nomorPenyerahan,
        'nama_barang': namaBarang,
        'jumlah': jumlah,
        'satuan': satuan,
        'konveksi': konveksi.trim(),
        'ukuran': ukuran,
        'keterangan': (item['keterangan'] ?? '').toString().trim(),
        'user': user,
        'status': 'menunggu',
        'jumlahDiterima': 0,
        'waktu': waktu,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  /// ================= BARANG KELUAR =================
  /// Mencatat penyerahan barang ke konveksi tanpa mengubah stok gudang.
  static Future<void> barangKeluar({
    String? barangId,
    required String namaBarang,
    required int jumlah,
    required String satuan,
    required String konveksi,
    required String ukuran,
    String keterangan = '',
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
    if (ukuran.trim().isEmpty) {
      throw ArgumentError.value(ukuran, 'ukuran', 'Tidak boleh kosong');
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
        'nama_barang': namaBarang,
        'jumlah': jumlah,
        'satuan': satuan,
        'konveksi': konveksi.trim(),
        'ukuran': ukuran.trim(),
        'keterangan': keterangan.trim(),
        'user': FirebaseAuth.instance.currentUser?.email ?? 'unknown',
        'status': 'menunggu',
        'waktu': waktu,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
