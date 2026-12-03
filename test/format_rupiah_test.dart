import 'package:flutter_test/flutter_test.dart';
import 'package:pbl_finance/utils/format_rupiah.dart';

void main() {
  test(
    'formats numeric and string Rupiah values with thousands separators',
    () {
      expect(formatRupiah(35000), 'Rp 35.000');
      expect(formatRupiah(5000000.0), 'Rp 5.000.000');
      expect(formatRupiah('15000'), 'Rp 15.000');
      expect(formatRupiah('Rp 5.000.000'), 'Rp 5.000.000');
    },
  );
}
