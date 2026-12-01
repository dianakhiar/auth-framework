import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

String _tanggalDokumen(DateTime tanggal) =>
    DateFormat('dd MMMM yyyy, HH:mm', 'id_ID').format(tanggal);

pw.Widget _baris(String label, String nilai) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 5),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(width: 125, child: pw.Text(label)),
        pw.Text(': '),
        pw.Expanded(child: pw.Text(nilai.isEmpty ? '-' : nilai)),
      ],
    ),
  );
}

Future<void> cetakSuratJalanKonveksi({
  required String nomor,
  required String konveksi,
  required String namaBarang,
  required int jumlah,
  required String satuan,
  required String ukuran,
  required String keterangan,
  required DateTime waktu,
}) async {
  await initializeDateFormatting('id_ID', null);
  final pdf = pw.Document();
  pdf.addPage(pw.Page(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(36),
    build: (context) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Center(child: pw.Text('SURAT JALAN / BUKTI PENYERAHAN',
          style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold))),
        pw.SizedBox(height: 5),
        pw.Center(child: pw.Text('GUDANG')),
        pw.SizedBox(height: 24),
        _baris('Nomor dokumen', nomor),
        _baris('Tanggal ambil', _tanggalDokumen(waktu)),
        _baris('Nama konveksi', konveksi),
        pw.SizedBox(height: 18),
        pw.Text('RINCIAN BARANG',
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey700),
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey300),
              children: ['Nama Barang', 'Jumlah', 'Satuan', 'Ukuran', 'Keterangan']
                  .map((v) => pw.Padding(
                    padding: const pw.EdgeInsets.all(7),
                    child: pw.Text(v, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
                  )).toList(),
            ),
            pw.TableRow(children: [
              namaBarang, jumlah.toString(), satuan, ukuran, keterangan.isEmpty ? '-' : keterangan
            ].map((v) => pw.Padding(
              padding: const pw.EdgeInsets.all(7),
              child: pw.Text(v, style: const pw.TextStyle(fontSize: 9)),
            )).toList()),
          ],
        ),
        pw.Spacer(),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Column(children: [pw.Text('Yang menyerahkan'), pw.SizedBox(height: 65), pw.Text('(____________________)')]),
            pw.Column(children: [pw.Text('Penerima / Konveksi'), pw.SizedBox(height: 65), pw.Text('(____________________)')]),
          ],
        ),
      ],
    ),
  ));
  await Printing.layoutPdf(
    name: 'surat_jalan_$nomor',
    onLayout: (_) async => pdf.save(),
  );
}

Future<void> cetakSuratTerimaKonveksi({
  required String nomor,
  required String konveksi,
  required String namaBarang,
  required int jumlahDiserahkan,
  required int jumlahDiterima,
  required String satuan,
  required String warna,
  required String ukuran,
  required String keterangan,
  required DateTime waktu,
}) async {
  await initializeDateFormatting('id_ID', null);
  final pdf = pw.Document();
  pdf.addPage(pw.Page(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(36),
    build: (context) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Center(child: pw.Text('SURAT TANDA TERIMA BARANG',
          style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold))),
        pw.SizedBox(height: 5),
        pw.Center(child: pw.Text('HASIL KONVEKSI')),
        pw.SizedBox(height: 24),
        _baris('Nomor dokumen', nomor),
        _baris('Tanggal diterima', _tanggalDokumen(waktu)),
        _baris('Nama konveksi', konveksi),
        pw.SizedBox(height: 18),
        pw.Text('RINCIAN BARANG',
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey700),
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey300),
              children: ['Nama Barang', 'Diserahkan', 'Diterima', 'Satuan', 'Warna', 'Ukuran']
                  .map((v) => pw.Padding(
                    padding: const pw.EdgeInsets.all(7),
                    child: pw.Text(v, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
                  )).toList(),
            ),
            pw.TableRow(children: [
              namaBarang, jumlahDiserahkan.toString(), jumlahDiterima.toString(),
              satuan, warna, ukuran
            ].map((v) => pw.Padding(
              padding: const pw.EdgeInsets.all(7),
              child: pw.Text(v, style: const pw.TextStyle(fontSize: 9)),
            )).toList()),
          ],
        ),
        pw.SizedBox(height: 12),
        _baris('Keterangan', keterangan),
        pw.Spacer(),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Column(children: [pw.Text('Yang menyerahkan'), pw.SizedBox(height: 65), pw.Text('(____________________)')]),
            pw.Column(children: [pw.Text('Yang menerima'), pw.SizedBox(height: 65), pw.Text('(____________________)')]),
          ],
        ),
      ],
    ),
  ));
  await Printing.layoutPdf(
    name: 'surat_terima_$nomor',
    onLayout: (_) async => pdf.save(),
  );
}
