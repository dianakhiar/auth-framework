import 'package:cloud_firestore/cloud_firestore.dart';

class LaporanService {
  final _db = FirebaseFirestore.instance;

  // ================= BARANG MASUK =================
  Future<List<Map<String, dynamic>>> getLaporanMasuk(
    Timestamp startTs,
    Timestamp endTs,
  ) async {
    final List<Map<String, dynamic>> result = [];

    // 1️⃣ BARANG MASUK MANUAL (data tunggal)
    final snapMasuk =
        await _db
            .collection('barang_masuk')
            .where('waktu', isGreaterThanOrEqualTo: startTs)
            .where('waktu', isLessThanOrEqualTo: endTs)
            .orderBy('waktu')
            .get();

    for (var d in snapMasuk.docs) {
      final data = d.data();
      result.add({
        'namaBarang': data['nama_barang'] ?? data['namaBarang'] ?? '-',
        'jumlah': data['jumlah'] ?? 0,
        'satuan': data['satuan'] ?? '-',
        'konveksi': data['konveksi'] ?? '-',
        'bahanDiserahkan': data['bahanDiserahkan'] ?? '-',
        'user': data['email'] ?? '-',
        'waktu': (data['waktu'] as Timestamp).toDate(),
        'tipe': 'Manual',
      });
    }

    // 2️⃣ BARANG MASUK DARI PESANAN (data tunggal)
    final snapPesanan =
        await _db
            .collection('pesanan')
            .where('jumlahDiterima', isGreaterThan: 0)
            .get();

    for (var d in snapPesanan.docs) {
      final data = d.data();
      final tanggalPesanan =
          (data['tanggalPesanan'] as Timestamp?)?.toDate() ??
          (data['createdAt'] as Timestamp).toDate();

      if (!tanggalPesanan.isBefore(startTs.toDate()) &&
          !tanggalPesanan.isAfter(endTs.toDate())) {
        result.add({
          'namaBarang': data['nama_barang'] ?? data['namaBarang'] ?? '-',
          'jumlah': data['jumlahDiterima'] ?? 0,
          'satuan': data['satuan'] ?? '-',
          'user': data['email'] ?? '-',
          'waktu': tanggalPesanan,
          'tipe': 'Pesanan',
        });
      }
    }

    result.sort((a, b) => (a['waktu'] as DateTime).compareTo(b['waktu']));

    return result;
  }

  // ================= BARANG KELUAR =================
  Future<List<Map<String, dynamic>>> getLaporanKeluar(
    Timestamp startTs,
    Timestamp endTs,
  ) async {
    final snap =
        await _db
            .collection('barang_keluar')
            .where('waktu', isGreaterThanOrEqualTo: startTs)
            .where('waktu', isLessThanOrEqualTo: endTs)
            .orderBy('waktu')
            .get();

    return snap.docs.map((d) {
      final data = d.data();
      return {
        'namaBarang': data['nama_barang'] ?? data['namaBarang'] ?? '-',
        'jumlah': data['jumlah'] ?? 0,
        'satuan': data['satuan'] ?? '-',
        'konveksi': data['konveksi'] ?? '-',
        'user': data['user'] ?? data['email'] ?? '-',
        'waktu': (data['waktu'] as Timestamp).toDate(),
        'tipe': 'Keluar',
      };
    }).toList();
  }
}
