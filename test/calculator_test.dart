import 'package:flutter_test/flutter_test.dart';
import 'package:trade_calculator/calculator.dart';
void main(){
 test('long risk limited',(){final r=calculate('100','150','148','10','10','2',6);expect(r.quantity.toString(),'5');expect(r.target.toString(),'154');expect(r.loss.toString(),'10');expect(r.margin.toString(),'75');});
 test('short',(){final r=calculate('100','150','152','10','10','2',6);expect(r.long,false);expect(r.target.toString(),'146');});
 test('margin cap and floor',(){final r=calculate('100','150','149.99','1','10','2',2);expect(r.marginLimited,true);expect(r.quantity.toString(),'0.66');expect(r.margin.toString(),'99');});
 test('invalid stop',(){expect(()=>calculate('100','150','150','10','10','2',6),throwsFormatException);});
 test('invalid target',(){expect(()=>calculate('100','10','20','10','10','2',6),throwsFormatException);});
 test('risk floor',(){final r=calculate('100','150','147','10','10','2',2);expect(r.quantity.toString(),'3.33');expect(r.loss.toString(),'9.99');});
}
