import 'package:flutter_test/flutter_test.dart';
import 'package:pbl_finance/models/budget_model.dart';
import 'package:pbl_finance/services/budget_services.dart';

void main() {
  setUp(() => BudgetServices.daftarBudget.clear());
  tearDown(() => BudgetServices.daftarBudget.clear());

  test('used budget displays full usage and can be reverted', () {
    final budget = BudgetModel(
      id: 'budget-1',
      kategori: 'Makanan',
      batasNominal: 500000,
      terpakai: 120000,
      sudahDigunakan: true,
    );

    expect(budget.nominalTerpakaiTampilan, 500000);
    expect(budget.persentase, 1);
    expect(budget.sisa, 0);

    final reverted = budget.copyWith(sudahDigunakan: false);
    expect(reverted.nominalTerpakaiTampilan, 120000);
    expect(reverted.persentase, closeTo(0.24, 0.0001));
  });

  test('budget serialization preserves numeric and boolean fields', () {
    final budget = BudgetModel.fromMap({
      'id': 'budget-1',
      'kategori': 'Makanan',
      'batas_nominal': '500000',
      'terpakai': 120000,
      'sudah_digunakan': 1,
    });

    expect(budget.batasNominal, 500000);
    expect(budget.terpakai, 120000);
    expect(budget.sudahDigunakan, isTrue);
    expect(budget.toMap()['sudah_digunakan'], isTrue);
  });

  test('used budget total only includes budgets marked as used', () {
    BudgetServices.daftarBudget.addAll([
      BudgetModel(
        id: 'budget-1',
        kategori: 'Makanan',
        batasNominal: 500000,
        sudahDigunakan: true,
      ),
      BudgetModel(id: 'budget-2', kategori: 'Transport', batasNominal: 250000),
    ]);

    expect(BudgetServices.totalBudgetSudahDigunakan, 500000);
    expect(BudgetServices.totalTerpakai, 500000);
  });

  test('AI summary includes each budget usage status', () {
    BudgetServices.daftarBudget.addAll([
      BudgetModel(
        id: 'budget-1',
        kategori: 'Makanan',
        batasNominal: 500000,
        sudahDigunakan: true,
      ),
      BudgetModel(id: 'budget-2', kategori: 'Transport', batasNominal: 250000),
    ]);

    final summary = BudgetServices.ringkasanBudgetUntukAI();
    expect(summary, contains('(100% - Batas tercapai - Sudah Digunakan)'));
    expect(summary, contains('Belum Digunakan'));
  });
}
