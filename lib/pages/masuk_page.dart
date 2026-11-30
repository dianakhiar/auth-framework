import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/firestore_service.dart';
import '../utils/barang_dialog_helper.dart';

class BarangMasukPage extends StatefulWidget {
  const BarangMasukPage({super.key});

  @override
  State<BarangMasukPage> createState() => _BarangMasukPageState();
}

class _BarangMasukPageState extends State<BarangMasukPage> {
  final TextEditingController jumlahCtrl = TextEditingController();
  String satuan = 'pcs';

  final List<String> daftarSatuan = ['pcs', 'kodi'];

  @override
  void dispose() {
    jumlahCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Barang Masuk'),
          bottom: const TabBar(
            tabs: [Tab(text: 'Hasil Konveksi'), Tab(text: 'Stok Barang')],
          ),
        ),
        body: TabBarView(children: [_buildPenyerahanTab(), _buildStokTab()]),
        floatingActionButton: FloatingActionButton(
          tooltip: 'Tambah data barang',
          child: const Icon(Icons.add),
          onPressed: () => BarangDialogHelper.showTambahBarangDialog(context),
        ),
      ),
    );
  }

  Widget _buildPenyerahanTab() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirestoreService.getPenyerahanKonveksi(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text('Gagal memuat penyerahan:\n${snapshot.error}'),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Center(
            child: Text(
              'Belum ada data penyerahan dari halaman Barang Keluar.',
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data();
            final namaBahan = (data['namaBarang'] ?? '-').toString();
            final konveksi = (data['konveksi'] ?? '-').toString();
            final jumlah = (data['jumlah'] ?? 0).toString();
            final satuanBarang = (data['satuan'] ?? 'pcs').toString();
            final waktu = data['waktu'];
            final tanggal =
                waktu is Timestamp
                    ? MaterialLocalizations.of(
                      context,
                    ).formatShortDate(waktu.toDate())
                    : '-';

            return Card(
              child: ListTile(
                title: Text(konveksi),
                subtitle: Text(
                  'Bahan: $namaBahan\n'
                  'Diserahkan: $jumlah $satuanBarang • $tanggal',
                ),
                isThreeLine: true,
                trailing: IconButton(
                  tooltip: 'Catat barang jadi diterima',
                  icon: const Icon(Icons.move_to_inbox_outlined),
                  onPressed:
                      () => _dialogTerimaHasil(
                        penyerahanId: doc.id,
                        namaBahan: namaBahan,
                        konveksi: konveksi,
                        jumlahBahan: jumlah,
                        satuanBahan: satuanBarang,
                      ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildStokTab() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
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
                border: TableBorder.all(color: Colors.grey.shade300, width: 1),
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
                        (data['nama_barang'] ?? data['namaBarang'] ?? '-')
                            .toString();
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
                              tooltip: 'Tambah stok',
                              icon: const Icon(Icons.add, size: 20),
                              onPressed:
                                  () => _dialogMasuk(
                                    barangId: doc.id,
                                    namaOrang: namaOrang,
                                    namaBarang: namaBarang,
                                    satuanBarang: satuanBarang,
                                  ),
                            ),
                          ),
                        ),
                        _buildDataCell(keterangan, textAlign: TextAlign.center),
                      ],
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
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

  Future<void> _dialogMasuk({
    required String barangId,
    required String namaOrang,
    required String namaBarang,
    required String satuanBarang,
  }) async {
    jumlahCtrl.clear();
    satuan = daftarSatuan.contains(satuanBarang) ? satuanBarang : 'pcs';

    await showDialog<void>(
      context: context,
      builder:
          (dialogContext) => StatefulBuilder(
            builder:
                (context, setDialogState) => AlertDialog(
                  title: Text('Barang Masuk - $namaBarang'),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: jumlahCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Jumlah'),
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
                        decoration: const InputDecoration(labelText: 'Satuan'),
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
                        if (jumlah == null || jumlah <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Masukkan jumlah lebih dari 0.'),
                            ),
                          );
                          return;
                        }

                        try {
                          await FirestoreService.barangMasuk(
                            barangId: barangId,
                            namaBarang: namaBarang,
                            jumlah: jumlah,
                            satuan: satuan,
                            keterangan: 'sesuai kebutuhan',
                            waktu: DateTime.now(),
                          );

                          if (!mounted || !dialogContext.mounted) return;
                          jumlahCtrl.clear();
                          Navigator.pop(dialogContext);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Barang masuk berhasil disimpan.'),
                            ),
                          );
                        } catch (e) {
                          if (!mounted || !dialogContext.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Gagal menyimpan barang masuk: $e'),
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

  Future<void> _dialogTerimaHasil({
    required String penyerahanId,
    required String namaBahan,
    required String konveksi,
    required String jumlahBahan,
    required String satuanBahan,
  }) async {
    final namaBarangCtrl = TextEditingController();
    jumlahCtrl.clear();
    satuan = 'pcs';
    String? kategori;

    try {
      await showDialog<void>(
        context: context,
        builder:
            (dialogContext) => StatefulBuilder(
              builder:
                  (dialogContext, setDialogState) => AlertDialog(
                    scrollable: true,
                    title: const Text('Terima Hasil Konveksi'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Konveksi: $konveksi\n'
                          'Bahan diserahkan: $namaBahan '
                          '($jumlahBahan $satuanBahan)',
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: namaBarangCtrl,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Nama barang jadi',
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: jumlahCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Jumlah barang jadi diterima',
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
                            labelText: 'Satuan barang jadi',
                          ),
                        ),
                        const SizedBox(height: 8),
                        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                          stream: FirestoreService.getKategoriBarang(),
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return Text(
                                'Gagal memuat kategori: ${snapshot.error}',
                              );
                            }
                            if (!snapshot.hasData) {
                              return const LinearProgressIndicator();
                            }
                            final kategoriTersedia =
                                snapshot.data!.docs
                                    .map(
                                      (doc) =>
                                          (doc.data()['nama'] ?? '').toString(),
                                    )
                                    .where((nama) => nama.isNotEmpty)
                                    .toList();
                            if (kategoriTersedia.isEmpty) {
                              return const Text(
                                'Tambahkan kategori melalui Pengaturan Kategori.',
                              );
                            }
                            return DropdownButtonFormField<String>(
                              initialValue:
                                  kategoriTersedia.contains(kategori)
                                      ? kategori
                                      : null,
                              items:
                                  kategoriTersedia
                                      .map(
                                        (item) => DropdownMenuItem(
                                          value: item,
                                          child: Text(item),
                                        ),
                                      )
                                      .toList(),
                              onChanged: (value) {
                                setDialogState(() => kategori = value);
                              },
                              decoration: const InputDecoration(
                                labelText: 'Kategori barang jadi',
                              ),
                            );
                          },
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
                          final namaBarangJadi = namaBarangCtrl.text.trim();
                          if (jumlah == null || jumlah <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Masukkan jumlah barang jadi lebih dari 0.',
                                ),
                              ),
                            );
                            return;
                          }
                          if (namaBarangJadi.isEmpty || kategori == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Nama barang jadi dan kategori wajib diisi.',
                                ),
                              ),
                            );
                            return;
                          }

                          try {
                            await FirestoreService.terimaHasilKonveksi(
                              penyerahanId: penyerahanId,
                              namaBarangJadi: namaBarangJadi,
                              jumlah: jumlah,
                              satuan: satuan,
                              kategori: kategori!,
                              waktu: DateTime.now(),
                            );
                            if (!mounted || !dialogContext.mounted) return;
                            Navigator.pop(dialogContext);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Barang jadi diterima dan stok berhasil diperbarui.',
                                ),
                              ),
                            );
                          } catch (error) {
                            if (!mounted || !dialogContext.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Gagal mencatat barang jadi: $error',
                                ),
                              ),
                            );
                          }
                        },
                        child: const Text('Simpan penerimaan'),
                      ),
                    ],
                  ),
            ),
      );
    } finally {
      namaBarangCtrl.dispose();
    }
  }
}
