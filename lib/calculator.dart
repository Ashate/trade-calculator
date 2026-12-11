import 'package:decimal/decimal.dart';

class TradeResult {
  final bool long, marginLimited;
  final Decimal quantity, target, loss, profit, margin, notional, budget, riskPercent, marginPercent;
  TradeResult(this.long, this.marginLimited, this.quantity, this.target, this.loss, this.profit, this.margin, this.notional, this.budget, this.riskPercent, this.marginPercent);
}

Decimal divide(Decimal a, Decimal b, [int scale = 24]) => (a / b).toDecimal(scaleOnInfinitePrecision: scale);

TradeResult calculate(String balance, String price, String stop, String leverage, String risk, String ratio, int precision) {
  final b = Decimal.parse(balance), p = Decimal.parse(price), s = Decimal.parse(stop), l = Decimal.parse(leverage), r = Decimal.parse(risk), k = Decimal.parse(ratio);
  final zero = Decimal.zero, hundred = Decimal.fromInt(100);
  if ([b,p,s,r,k].any((v) => v <= zero) || l < Decimal.one || r > hundred || p == s || precision < 0 || precision > 12) {
    throw const FormatException('请输入有效参数，止损价不能等于入场价');
  }
  final isLong = p > s;
  final d = (p-s).abs(), budget = divide(b*r,hundred);
  final target = isLong ? p+d*k : p-d*k;
  if (target <= zero) throw const FormatException('止盈价格必须大于零');
  // Compare exact products and floor the rational quantity before conversion.
  final limited = budget*p > b*l*d;
  final numerator = limited ? b*l : budget;
  final denominator = limited ? p : d;
  final factor = Decimal.parse('1${List.filled(precision, '0').join()}');
  final units = ((numerator*factor)/denominator).floor();
  final q = divide(Decimal.parse(units.toString()),factor);
  final loss = q*d, notional = q*p, margin = divide(notional,l);
  return TradeResult(isLong,limited,q,target,loss,loss*k,margin,notional,budget,divide(loss*hundred,b),divide(margin*hundred,b));
}
