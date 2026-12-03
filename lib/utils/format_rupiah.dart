String formatRupiah(dynamic nominal) {
  final num? nilai = switch (nominal) {
    num value => value,
    String value => _parseNominal(value),
    _ => num.tryParse(nominal.toString()),
  };
  final angka = nilai == null || (nilai is double && !nilai.isFinite)
      ? 0
      : nilai.round();
  final isNegatif = angka < 0;

  final hasil = angka.abs().toString().replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (Match m) => '${m[1]}.',
  );

  return isNegatif ? '-Rp $hasil' : 'Rp $hasil';
}

num? _parseNominal(String nominal) {
  var angka = nominal
      .replaceFirst(RegExp(r'^Rp\s*', caseSensitive: false), '')
      .replaceAll(RegExp(r'\s+'), '');

  if (angka.contains(',')) {
    angka = angka.replaceAll('.', '').replaceFirst(',', '.');
  } else if (RegExp(r'^-?\d{1,3}(\.\d{3})+$').hasMatch(angka)) {
    angka = angka.replaceAll('.', '');
  }

  return num.tryParse(angka);
}
