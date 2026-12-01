import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/firestore_service.dart';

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
        stream: FirestoreService.getBarang(),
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
            return const Center(child: Text('Belum ada data barang.'));
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: 900,
                child: Table(
                  border: TableBorder.all(
                    color: Colors.grey.shade300,
                    width: 1,
                  ),
                  columnWidths: const {
                    0: FlexColumnWidth(0.7),
                    1: FlexColumnWidth(1.7),
                    2: FlexColumnWidth(2),
                    3: FlexColumnWidth(1),
                    4: FlexColumnWidth(1),
                    5: FlexColumnWidth(0.8),
                    6: FlexColumnWidth(2),
                  },
                  children: [
                    TableRow(
                      decoration: BoxDecoration(color: Colors.blue.shade700),
                      children: [
                        _buildHeaderCell('No'),
                        _buildHeaderCell('Nama'),
                        _buildHeaderCell('Nama Barang'),
                        _buildHeaderCell('Stok'),
                        _buildHeaderCell('Satuan'),
                        _buildHeaderCell('Aksi'),
                        _buildHeaderCell('Keterangan'),
                      ],
                    ),
                    ...docs.asMap().entries.map((entry) {
                      final index = entry.key;
                      final doc = entry.value;
                      final data = doc.data();

                      // 'nama' adalah nama orang; 'nama_barang' adalah nama produk.
                      final namaOrang = (data['nama'] ?? '-').toString();
                      final namaBarang =
                          (data['nama_barang'] ?? '-').toString();
                      final stok = (data['stok'] ?? 0).toString();
                      final satuanBarang = (data['satuan'] ?? 'pcs').toString();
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
                          _buildDataCell(namaOrang),
                          _buildDataCell(namaBarang),
                          _buildDataCell(stok, textAlign: TextAlign.center),
                          _buildDataCell(
                            satuanBarang,
                            textAlign: TextAlign.center,
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 8,
                            ),
                            child: Center(
                              child: IconButton(
                                tooltip: 'Serahkan ke konveksi',
                                icon: const Icon(Icons.outbox, size: 20),
                                onPressed:
                                    () => _dialogKeluar(
                                      barangId: doc.id,
                                      namaBarang: namaBarang,
                                      satuanBarang: satuanBarang,
                                    ),
                              ),
                            ),
                          ),
                          _buildDataCell(
                            keterangan,
                            textAlign: TextAlign.center,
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
    String? barangId,
    String namaBarang = '',
    String satuanBarang = 'pcs',
  }) async {
    namaBarangCtrl.text = namaBarang == '-' ? '' : namaBarang;
    jumlahCtrl.clear();
    konveksiCtrl.clear();
    ukuranCtrl.clear();
    keteranganCtrl.clear();
    satuan = daftarSatuan.contains(satuanBarang) ? satuanBarang : 'pcs';

    await showDialog<void>(
      context: context,
      builder:
          (dialogContext) => StatefulBuilder(
            builder:
                (context, setDialogState) => AlertDialog(
                  scrollable: true,
                  title: const Text('Serahkan Barang ke Konveksi'),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Catat penyerahan barang mentah ke konveksi. '
                        'Stok gudang tidak akan berubah.',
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
                          await FirestoreService.barangKeluar(
                            barangId: barangId,
                            namaBarang: namaBarangDiserahkan,
                            jumlah: jumlah,
                            satuan: satuan,
                            konveksi: konveksi,
                            ukuran: ukuranCtrl.text.trim(),
                            keterangan: keteranganCtrl.text.trim(),
                            waktu: Timestamp.now(),
                          );

                          if (!mounted || !dialogContext.mounted) return;
                          namaBarangCtrl.clear();
                          jumlahCtrl.clear();
                          keteranganCtrl.clear();
                          Navigator.pop(dialogContext);
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Penyerahan barang berhasil dicatat. Stok gudang tidak berubah.',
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
                      child: const Text('Simpan'),
                    ),
                  ],
                ),
          ),
    );
  }
}
