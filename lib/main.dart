import 'dart:convert';
// Flutter 3.50 retains this compatibility library.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'calculator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(TradeApp(await SharedPreferences.getInstance()));
}
class TradeApp extends StatefulWidget {
  final SharedPreferences prefs;
  const TradeApp(this.prefs,{super.key});
  @override State<TradeApp> createState()=>_TradeAppState();
}
class _TradeAppState extends State<TradeApp> {
  late final prefs=widget.prefs;
  final inputs=List.generate(3, (_) => TextEditingController());
  late List<String> settings=[prefs.getString('leverage')??'10',prefs.getString('ratio')??'2',prefs.getString('risk')??'10'];
  late int precision=prefs.getInt('precision')??6;
  late int theme=prefs.getInt('theme')??0;
  late List<String> history=prefs.getStringList('history')??[];
  int tab=0;
  @override void dispose(){for(final c in inputs){c.dispose();}super.dispose();}
  @override Widget build(BuildContext context)=>MaterialApp(
    debugShowCheckedModeBanner:false,title:'金融计算器',theme:ThemeData(colorSchemeSeed:Colors.indigo,useMaterial3:true),darkTheme:ThemeData(colorSchemeSeed:Colors.indigo,brightness:Brightness.dark,useMaterial3:true),themeMode:ThemeMode.values[theme],
    home:Builder(builder:(context)=>Scaffold(appBar:AppBar(title:Text(['金融计算器','计算历史','全局设置'][tab])),body:SafeArea(child:tab==0?calculator(context):tab==1?historyPage(context):SettingsPage(key:ValueKey('$precision-$theme-${settings.join()}'),values:settings,precision:precision,theme:theme,onSave:(v,p,t) async {
      await prefs.setString('leverage',v[0]);await prefs.setString('ratio',v[1]);await prefs.setString('risk',v[2]);await prefs.setInt('precision',p);await prefs.setInt('theme',t);
      if(mounted)setState((){settings=v;precision=p;theme=t;tab=0;});
    })),bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(i)=>setState(()=>tab=i),destinations:const [NavigationDestination(icon:Icon(Icons.calculate_outlined),label:'计算'),NavigationDestination(icon:Icon(Icons.history),label:'历史'),NavigationDestination(icon:Icon(Icons.settings_outlined),label:'设置')]))));
  Widget calculator(BuildContext context){
    TradeResult? result; String? error;
    if(inputs.every((c)=>c.text.trim().isNotEmpty)){
      try{result=calculate(inputs[0].text.trim(),inputs[1].text.trim(),inputs[2].text.trim(),settings[0],settings[2],settings[1],precision);}catch(e){error=e is FormatException?e.message:'参数无效';}
    }
    final r=result;
    final labels=['账户可用资金','标的当前价格','止损价格'];
    final rows=r==null?<String,String>{}:{'交易方向':r.long?'做多 LONG':'做空 SHORT','可开仓数量':r.quantity.toString(),'止盈价格':r.target.toString(),'最大允许亏损':r.budget.toString(),'预计止损亏损':r.loss.toString(),'预计止盈收益':r.profit.toString(),'所需保证金':r.margin.toString(),'仓位名义价值':r.notional.toString(),'实际风险率':'${r.riskPercent.toDouble().toStringAsFixed(4)}%','保证金占用率':'${r.marginPercent.toDouble().toStringAsFixed(4)}%'};
    return ListView(padding:const EdgeInsets.all(16),children:[
      Card(child:Padding(padding:const EdgeInsets.all(16),child:Text('杠杆 ${settings[0]}x    盈亏比 ${settings[1]}:1    风险 ${settings[2]}%'))),
      for(int i=0;i<3;i++) Padding(padding:const EdgeInsets.symmetric(vertical:8),child:TextField(controller:inputs[i],keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:InputDecoration(labelText:labels[i],border:const OutlineInputBorder()),onChanged:(_)=>setState((){}))),
      if(error!=null)Text(error,style:TextStyle(color:Theme.of(context).colorScheme.error)),
      if(r!=null)...[
        Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(children:[for(final e in rows.entries)Padding(padding:const EdgeInsets.symmetric(vertical:7),child:Row(children:[Expanded(child:Text(e.key)),Expanded(child:SelectableText(e.value,textAlign:TextAlign.end,style:TextStyle(fontWeight:FontWeight.bold,fontSize:e.key=='可开仓数量'||e.key=='止盈价格'?22:14)))]))]))),
        if(r.marginLimited)const Text('受保证金限制，已降低仓位。'),
        if(r.quantity.toString()=='0')const Text('当前精度下可开仓数量为零。'),
        FilledButton.icon(onPressed:() async {await Clipboard.setData(ClipboardData(text:[for(final e in rows.entries)'${e.key}：${e.value}','入场：${inputs[1].text}','止损：${inputs[2].text}'].join('\n')));if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('已复制')));},icon:const Icon(Icons.copy),label:const Text('复制结果')),
        OutlinedButton(onPressed:() async {final entry=jsonEncode({'time':DateTime.now().toIso8601String(),'inputs':inputs.map((c)=>c.text).toList(),'settings':settings,'precision':precision,'result':rows});setState(()=>history.insert(0,entry));await prefs.setStringList('history',history);if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('已保存')));},child:const Text('保存记录')),
      ],
      TextButton(onPressed:()=>setState(()=>inputs.forEach((c)=>c.clear())),child:const Text('清空输入')),
      const Text('仅适用于线性合约。未计入手续费、滑点、资金费率及强平风险。',style:TextStyle(fontSize:12))]);
  }
  Widget historyPage(BuildContext context)=>history.isEmpty?const Center(child:Text('暂无记录')):ListView.builder(itemCount:history.length,itemBuilder:(context,i){final item=jsonDecode(history[i]) as Map<String,dynamic>;final result=item['result'] as Map;return Card(child:ListTile(title:Text('${result['交易方向']} · 数量 ${result['可开仓数量']}'),subtitle:Text('${item['time'].toString().replaceFirst('T',' ').split('.').first}\n止盈 ${result['止盈价格']}'),onTap:() async {final v=List<String>.from(item['settings']);final p=item['precision'] as int;await prefs.setString('leverage',v[0]);await prefs.setString('ratio',v[1]);await prefs.setString('risk',v[2]);await prefs.setInt('precision',p);if(mounted)setState((){settings=v;precision=p;for(int j=0;j<3;j++){inputs[j].text=item['inputs'][j];}tab=0;});},trailing:IconButton(icon:const Icon(Icons.delete_outline),onPressed:() async {setState(()=>history.removeAt(i));await prefs.setStringList('history',history);})));});
}
class SettingsPage extends StatefulWidget {
  final List<String> values;final int precision,theme;final Future<void> Function(List<String>,int,int) onSave;
  const SettingsPage({super.key,required this.values,required this.precision,required this.theme,required this.onSave});
  @override State<SettingsPage> createState()=>_SettingsPageState();
}
class _SettingsPageState extends State<SettingsPage>{
  late final controllers=widget.values.map((v)=>TextEditingController(text:v)).toList();late int precision=widget.precision,theme=widget.theme;String? error;bool saving=false;
  @override void dispose(){for(final c in controllers){c.dispose();}super.dispose();}
  @override Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(16),children:[
    for(int i=0;i<3;i++) Padding(padding:const EdgeInsets.symmetric(vertical:8),child:TextField(controller:controllers[i],keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:InputDecoration(labelText:['杠杆倍数','盈亏比（收益 / 风险）','资金风险率（%）'][i],border:const OutlineInputBorder()))),
    DropdownButtonFormField<int>(key:ValueKey(precision),initialValue:precision,decoration:const InputDecoration(labelText:'仓位小数位数（向下取整）'),items:[for(int i=0;i<=12;i++)DropdownMenuItem(value:i,child:Text('$i'))],onChanged:(v)=>setState(()=>precision=v!)),
    DropdownButtonFormField<int>(key:ValueKey(theme),initialValue:theme,decoration:const InputDecoration(labelText:'主题'),items:[for(int i=0;i<3;i++)DropdownMenuItem(value:i,child:Text(['跟随系统','浅色','深色'][i]))],onChanged:(v)=>setState(()=>theme=v!)),
    if(error!=null)Text(error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
    const SizedBox(height:20),FilledButton(onPressed:saving?null:() async {final v=controllers.map((c)=>c.text.trim()).toList();try{calculate('100','100','99',v[0],v[2],v[1],precision);setState(()=>saving=true);await widget.onSave(v,precision,theme);}catch(e){if(mounted)setState((){error='设置无效或保存失败';saving=false;});}},child:const Text('保存设置')),
    TextButton(onPressed:()=>setState((){controllers[0].text='10';controllers[1].text='2';controllers[2].text='10';precision=6;theme=0;error=null;}),child:const Text('恢复默认设置'))]);
}
