class Transaksi {
  const Transaksi({
    required this.id,
    this.firebaseId,
    required this.judul_transaksi,
    required this.nominal,
    required this.tipe_transaksi,
    required this.nama_kategori,
    required this.tanggal,
  });

  final int id;
  final String? firebaseId;
  final String judul_transaksi;
  final double nominal;
  final String tipe_transaksi;
  final String nama_kategori;
  final DateTime tanggal;
}