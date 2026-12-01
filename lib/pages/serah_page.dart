import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/firestore_service.dart';
import '../utils/dokumen_konveksi_pdf.dart';

class BarangKeluarPage extends StatefulWidget {
  const BarangKeluarPage({super.key});

  @override
  State<BarangKeluarPage> createState() => _BarangKeluarPageState();
}

class _BarangKeluarPageState extends State<BarangKeluarPage> {
  final TextEditingController namaBarangCtrl = TextEditingController();
  final TextEditingController jumlahCtrl = TextEditingController();
  final TextEditingController konveksiCtrl = TextEditingController();
  final TextEditingController ukuranCtrl = TextEditingController();
  final TextEditingController keteranganCtrl = TextEditingController();
  String satuan = 'pcs';

  final List<String> daftarSatuan = ['pcs', 'kodi'];

  @override
  void dispose() {
    namaBarangCtrl.dispose();
    jumlahCtrl.dispose();
    konveksiCtrl.dispose();
    ukuranCtrl.dispose();
    keteranganCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Penyerahan ke Konveksi')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirestoreService.getPenyerahanKonveksi(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text('Gagal memuat data barang:\n${snapshot.error}'),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return const Center(child: Text('Belum ada data penyerahan ke konveksi.'));
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: 1150,
                child: Table(
                  border: TableBorder.all(
                    color: Colors.grey.shade300,
                    width: 1,
                  ),
                  columnWidths: const {
                    0: FlexColumnWidth(0.7),
                    1: FlexColumnWidth(1.6),
                    2: FlexColumnWidth(1.7),
                    3: FlexColumnWidth(2),
                    4: FlexColumnWidth(1),
                    5: FlexColumnWidth(0.9),
                    6: FlexColumnWidth(1),
                    7: FlexColumnWidth(1.8),
                    8: FlexColumnWidth(0.9),
                  },
                  children: [
                    TableRow(
                      decoration: BoxDecoration(color: Colors.blue.shade700),
                      children: [
                        _buildHeaderCell('No'),
                        _buildHeaderCell('Tanggal Ambil'),
                        _buildHeaderCell('Nama Konveksi'),
                        _buildHeaderCell('Nama Barang'),
                        _buildHeaderCell('Jumlah'),
                        _buildHeaderCell('Satuan'),
                        _buildHeaderCell('Ukuran'),
                        _buildHeaderCell('Keterangan'),
                        _buildHeaderCell('Aksi'),
                      ],
                    ),
                    ...docs.asMap().entries.map((entry) {
                      final index = entry.key;
                      final doc = entry.value;
                      final data = doc.data();

                      final tanggalAmbil = _formatTanggalAmbil(data['waktu']);
                      final konveksi = (data['konveksi'] ?? '-').toString();
                      final namaBarang = (data['nama_barang'] ?? data['namaBarang'] ?? '-').toString();
                      final jumlah = (data['jumlah'] ?? 0).toString();
                      final satuanBarang = (data['satuan'] ?? 'pcs').toString();
                      final ukuran = (data['ukuran'] ?? '-').toString();
                      final keterangan = (data['keterangan'] ?? '-').toString();

                      return TableRow(
                        decoration: BoxDecoration(
                          color:
                              index.isEven ? Colors.grey.shade50 : Colors.white,
                        ),
                        children: [
                          _buildDataCell(
                            '${index + 1}',
                            textAlign: TextAlign.center,
                          ),
                          _buildDataCell(tanggalAmbil, textAlign: TextAlign.center),
                          _buildDataCell(konveksi),
                          _buildDataCell(namaBarang),
                          _buildDataCell(jumlah, textAlign: TextAlign.center),
                          _buildDataCell(satuanBarang, textAlign: TextAlign.center),
                          _buildDataCell(ukuran, textAlign: TextAlign.center),
                          _buildDataCell(keterangan, textAlign: TextAlign.center),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                            child: Center(
                              child: IconButton(
                                tooltip: 'Edit penyerahan',
                                icon: const Icon(Icons.edit, size: 20),
                                onPressed: () => _dialogKeluar(
                                  penyerahanId: doc.id,
                                  namaBarang: namaBarang,
                                  jumlah: jumlah,
                                  konveksi: konveksi,
                                  ukuran: ukuran,
                                  satuanBarang: satuanBarang,
                                  keterangan: keterangan,
                                  waktuLama: data['waktu'] is Timestamp
                                      ? (data['waktu'] as Timestamp).toDate()
                                      : DateTime.now(),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    }),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Tambah penyerahan ke konveksi',
        onPressed: () => _dialogKeluar(),
        child: const Icon(Icons.add, color: Colors.green),
      ),
    );
  }

  String _formatTanggalAmbil(dynamic value) {
    DateTime? tanggal;
    if (value is Timestamp) {
      tanggal = value.toDate().toLocal();
    } else if (value is DateTime) {
      tanggal = value.toLocal();
    }

    if (tanggal == null) return '-';
    final hari = tanggal.day.toString().padLeft(2, '0');
    final bulan = tanggal.month.toString().padLeft(2, '0');
    final tahun = tanggal.year.toString();
    final jam = tanggal.hour.toString().padLeft(2, '0');
    final menit = tanggal.minute.toString().padLeft(2, '0');
    return '$hari/$bulan/$tahun $jam:$menit';
  }

  Widget _buildHeaderCell(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildDataCell(String text, {TextAlign textAlign = TextAlign.left}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12),
        textAlign: textAlign,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Future<void> _dialogKeluar({
    String? penyerahanId,
    String namaBarang = '',
    String jumlah = '',
    String konveksi = '',
    String ukuran = '',
    String satuanBarang = 'pcs',
    String keterangan = '',
    DateTime? waktuLama,
  }) async {
    final konveksiLama = konveksi;
    final namaBarangLama = namaBarang;
    final jumlahLama = jumlah;
    final satuanLama = satuanBarang;
    final ukuranLama = ukuran;
    final keteranganLama = keterangan;
    namaBarangCtrl.text = namaBarang == '-' ? '' : namaBarang;
    jumlahCtrl.text = jumlah;
    konveksiCtrl.text = konveksi == '-' ? '' : konveksi;
    ukuranCtrl.text = ukuran == '-' ? '' : ukuran;
    keteranganCtrl.text = keterangan == '-' ? '' : keterangan;
    satuan = daftarSatuan.contains(satuanBarang) ? satuanBarang : 'pcs';
    final sedangEdit = penyerahanId != null;

    await showDialog<void>(
      context: context,
      builder:
          (dialogContext) => StatefulBuilder(
            builder:
                (context, setDialogState) => AlertDialog(
                  scrollable: true,
                  title: Text(sedangEdit ? 'Edit Penyerahan ke Konveksi' : 'Serahkan Barang ke Konveksi'),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Data penyerahan ke konveksi. Perubahan ini tidak mengubah stok gudang.',
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: konveksiCtrl,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Nama konveksi',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: namaBarangCtrl,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Nama barang',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: jumlahCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Jumlah barang',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: ukuranCtrl,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Ukuran',
                          hintText: 'Contoh: S, M, L, XL',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: keteranganCtrl,
                        textCapitalization: TextCapitalization.sentences,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Keterangan',
                          hintText: 'Warna barang tulis disini (opsional)',
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: satuan,
                        items:
                            daftarSatuan
                                .map(
                                  (item) => DropdownMenuItem(
                                    value: item,
                                    child: Text(item),
                                  ),
                                )
                                .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() => satuan = value);
                          }
                        },
                        decoration: const InputDecoration(
                          labelText: 'Satuan barang',
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Batal'),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        final jumlah = int.tryParse(jumlahCtrl.text.trim());
                        final konveksi = konveksiCtrl.text.trim();
                        final namaBarangDiserahkan = namaBarangCtrl.text.trim();
                        if (jumlah == null || jumlah <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Masukkan jumlah lebih dari 0.'),
                            ),
                          );
                          return;
                        }
                        if (konveksi.isEmpty || namaBarangDiserahkan.isEmpty) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Nama konveksi dan nama barang wajib diisi.',
                              ),
                            ),
                          );
                          return;
                        }
                        if (ukuranCtrl.text.trim().isEmpty) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                              content: Text('Ukuran barang wajib diisi.'),
                            ),
                          );
                          return;
                        }

                        try {
                          if (sedangEdit) {
                            final waktuRevisi = DateTime.now();
                            await FirestoreService.updatePenyerahanKonveksi(
                              penyerahanId: penyerahanId!,
                              namaBarang: namaBarangDiserahkan,
                              jumlah: jumlah,
                              satuan: satuan,
                              konveksi: konveksi,
                              ukuran: ukuranCtrl.text.trim(),
                              keterangan: keteranganCtrl.text.trim(),
                            );
                            try {
                              await cetakKuitansiRevisiKonveksi(
                                nomor: 'SJ-$penyerahanId',
                                konveksiLama: konveksiLama,
                                namaBarangLama: namaBarangLama,
                                jumlahLama: int.tryParse(jumlahLama) ?? 0,
                                satuanLama: satuanLama,
                                ukuranLama: ukuranLama,
                                keteranganLama: keteranganLama,
                                waktuLama: waktuLama ?? waktuRevisi,
                                konveksiBaru: konveksiCtrl.text.trim(),
                                namaBarangBaru: namaBarangDiserahkan,
                                jumlahBaru: jumlah,
                                satuanBaru: satuan,
                                ukuranBaru: ukuranCtrl.text.trim(),
                                keteranganBaru: keteranganCtrl.text.trim(),
                                waktuRevisi: waktuRevisi,
                              );
                            } catch (printError) {
                              if (mounted) {
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(content: Text('Data berhasil direvisi, tetapi PDF revisi gagal dibuka: $printError')),
                                );
                              }
                            }
                          } else {
                            final waktuPenyerahan = DateTime.now();
                            await FirestoreService.barangKeluar(
                              namaBarang: namaBarangDiserahkan,
                              jumlah: jumlah,
                              satuan: satuan,
                              konveksi: konveksi,
                              ukuran: ukuranCtrl.text.trim(),
                              keterangan: keteranganCtrl.text.trim(),
                              waktu: Timestamp.fromDate(waktuPenyerahan),
                            );
                            try {
                              await cetakSuratJalanKonveksi(
                                nomor: 'SJ-${waktuPenyerahan.millisecondsSinceEpoch}',
                                konveksi: konveksi,
                                namaBarang: namaBarangDiserahkan,
                                jumlah: jumlah,
                                satuan: satuan,
                                ukuran: ukuranCtrl.text.trim(),
                                keterangan: keteranganCtrl.text.trim(),
                                waktu: waktuPenyerahan,
                              );
                            } catch (printError) {
                              if (mounted) {
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(content: Text('Data tersimpan, tetapi PDF surat jalan gagal dibuka: $printError')),
                                );
                              }
                            }
                          }

                          if (!mounted || !dialogContext.mounted) return;
                          namaBarangCtrl.clear();
                          jumlahCtrl.clear();
                          keteranganCtrl.clear();
                          Navigator.pop(dialogContext);
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(
                              content: Text(
                                sedangEdit
                                    ? 'Data penyerahan berhasil diperbarui.'
                                    : 'Penyerahan barang berhasil dicatat. Stok gudang tidak berubah.',
                              ),
                            ),
                          );
                        } catch (e) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Gagal menyimpan barang keluar: $e',
                              ),
                            ),
                          );
                        }
                      },
                      child: Text(sedangEdit ? 'Simpan Perubahan' : 'Simpan'),
                    ),
                  ],
                ),
          ),
    );
  }
}
