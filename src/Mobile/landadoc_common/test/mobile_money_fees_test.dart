import 'package:flutter_test/flutter_test.dart';
import 'package:landadoc_common/landadoc_common.dart';

// Same figures as MobileMoneyFeesTests on the C# side
void main() {
  test('fees come on top of the price: 1% LandaDoc, then 3% Makuta on price + 1%', () {
    final e = MobileMoneyFees.estimate(25);
    expect(e.landaDocFee, 0.25);
    expect(e.makutaFee, 0.76);   // 3% of 25.25 = 0.7575
    expect(e.total, 26.01);
  });

  test('round amounts', () {
    final e = MobileMoneyFees.estimate(100);
    expect(e.landaDocFee, 1.00);
    expect(e.makutaFee, 3.03);
    expect(e.total, 104.03);
  });

  test('cents round half away from zero', () {
    expect(MobileMoneyFees.landaDocFee(10.50), 0.11);   // 0.105
  });

  // Same figures as CashAtClinicTests on the C# side
  test('cash at the clinic: 40% deposit now, LandaDoc 1% of the whole price, the rest in cash', () {
    final d = MobileMoneyFees.estimateDeposit(30);
    expect(d.deposit, 12.00);
    expect(d.landaDocFee, 0.30);
    expect(d.makutaFee, 0.37);   // 3% of 12.30 = 0.369
    expect(d.total, 12.67);
    expect(d.cashDue, 18.00);
  });
}
