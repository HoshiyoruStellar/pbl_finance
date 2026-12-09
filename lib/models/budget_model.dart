class BudgetModel {
  final String id;
  final String kategori;
  final double batasNominal;
  final double terpakai;
  final bool sudahDigunakan;

  BudgetModel({
    required this.id,
    required this.kategori,
    required this.batasNominal,
    this.terpakai = 0,
    this.sudahDigunakan = false,
  });

  double get nominalTerpakaiTampilan =>
      sudahDigunakan && terpakai < batasNominal ? batasNominal : terpakai;

  double get persentase =>
      batasNominal > 0 ? nominalTerpakaiTampilan / batasNominal : 0.0;

  double get sisa => batasNominal - nominalTerpakaiTampilan;

  bool get isOverbudget => nominalTerpakaiTampilan > batasNominal;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'kategori': kategori,
      'batas_nominal': batasNominal,
      'terpakai': terpakai,
      'sudah_digunakan': sudahDigunakan,
    };
  }

  factory BudgetModel.fromMap(Map<String, dynamic> map) {
    return BudgetModel(
      id: map['id']?.toString() ?? '',
      kategori: map['kategori']?.toString() ?? '',
      batasNominal: _asDouble(map['batas_nominal'] ?? map['batasNominal']),
      terpakai: _asDouble(map['terpakai']),
      sudahDigunakan: _asBool(map['sudah_digunakan'] ?? map['sudahDigunakan']),
    );
  }

  BudgetModel copyWith({
    String? id,
    String? kategori,
    double? batasNominal,
    double? terpakai,
    bool? sudahDigunakan,
  }) {
    return BudgetModel(
      id: id ?? this.id,
      kategori: kategori ?? this.kategori,
      batasNominal: batasNominal ?? this.batasNominal,
      terpakai: terpakai ?? this.terpakai,
      sudahDigunakan: sudahDigunakan ?? this.sudahDigunakan,
    );
  }

  static double _asDouble(dynamic value) {
    final parsed = switch (value) {
      num number => number.toDouble(),
      String text => double.tryParse(text),
      _ => null,
    };
    return parsed == null || !parsed.isFinite ? 0 : parsed;
  }

  static bool _asBool(dynamic value) {
    return switch (value) {
      bool boolean => boolean,
      num number => number != 0,
      String text => text.toLowerCase() == 'true' || text == '1',
      _ => false,
    };
  }
}
