class Barang {
  String id;
  String namaBarang;
  int stok;

  Barang({required this.id, required this.namaBarang, required this.stok});

  Map<String, dynamic> toMap() {
    return {'nama_barang': namaBarang, 'stok': stok};
  }
}
