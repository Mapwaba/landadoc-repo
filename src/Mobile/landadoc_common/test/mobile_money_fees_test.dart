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
}
