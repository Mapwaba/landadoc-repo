// Mobile money fees added on top of the doctor's price, so the doctor receives all of it — the
// same rule as LandaDoc.Shared/Models/MobileMoneyFees.cs (keep both in step): LandaDoc's 1%, then
// Makuta's 3% worked out on price + 1%. The real Makuta fee is the one the Payment service returns;
// this is the estimate shown before paying.
class MobileMoneyFees {
  static const landaDocPercent = 1;
  static const makutaPercent = 3;

  static double landaDocFee(double price) => _percent(price, landaDocPercent);

  static ({double landaDocFee, double makutaFee, double total}) estimate(double price) {
    final landaDoc = landaDocFee(price);
    final makuta = _percent(price + landaDoc, makutaPercent);
    return (landaDocFee: landaDoc, makutaFee: makuta, total: _cents(price + landaDoc + makuta));
  }

  // Rounded to the cent, halves away from zero like the C# side; worked in cents to avoid
  // binary fractions (25.25 * 3 / 100 = 0.7575 → 0.76)
  static double _percent(double amount, int percent) => ((amount * 100).round() * percent / 100).round() / 100;

  static double _cents(double amount) => (amount * 100).round() / 100;
}
