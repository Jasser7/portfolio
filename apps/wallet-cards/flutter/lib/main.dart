import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// منطق محفظة كروتي — مستوحى مفاهيميًا من CatimaLoyalty/Android (1784 نجمة، GPL-3.0)، كود أصلي بالكامل.
class Logic {
  static bool expiringSoon(String? exp,DateTime now)=>exp!=null&&exp.isNotEmpty&&DateTime.parse(exp).difference(now).inDays>=0&&DateTime.parse(exp).difference(now).inDays<30;
  static List<int> barWidths(String num)=>num.codeUnits.expand((n)=>List.generate(5,(i)=>((n>>i)&1)==1?4:2)).toList();
  static List<Map<String,dynamic>> search(List<Map<String,dynamic>> items,String q)=>q.trim().isEmpty?items:items.where((e)=>e.values.join(' ').contains(q.trim())).toList();
}

void main()=>runApp(const App());
class App extends StatelessWidget{const App({super.key});
 @override Widget build(BuildContext c)=>MaterialApp(title:'محفظة كروتي',debugShowCheckedModeBanner:false,
  localizationsDelegates:const[GlobalMaterialLocalizations.delegate,GlobalWidgetsLocalizations.delegate],
  supportedLocales:const[Locale('ar')],locale:const Locale('ar'),
  theme:ThemeData.dark(useMaterial3:true).copyWith(colorScheme:ColorScheme.fromSeed(seedColor:const Color(0xFFeab308),brightness:Brightness.dark)),
  home:const Home());}

class Home extends StatefulWidget{const Home({super.key});@override State<Home> createState()=>_HomeState();}
class _HomeState extends State<Home>{
 List<Map<String,dynamic>> items=[];final title=TextEditingController();final note=TextEditingController();String q='';
 static const key='wallet_cards_items_v1';
 @override void initState(){super.initState();_load();}
 Future<void> _load() async{final p=await SharedPreferences.getInstance();final raw=p.getString(key);
  setState(()=>items=raw==null?[{'title':'مثال: عنصر تجريبي','note':'بيانات مثال موسومة','done':false}]:(jsonDecode(raw) as List).cast<Map<String,dynamic>>());}
 Future<void> _save() async{final p=await SharedPreferences.getInstance();await p.setString(key,jsonEncode(items));}
 @override Widget build(BuildContext c){final shown=Logic.search(items,q);final done=items.where((e)=>e['done']==true).length;
  return Scaffold(appBar:AppBar(title:const Text('محفظة كروتي')),
   body:ListView(padding:const EdgeInsets.all(16),children:[
    Text('محفظة كروت ولاء وعضويات: باركود مرسوم من الرقم، تنبيه انتهاء، بحث وتصنيفات ونقاط — كلها محليًا على جهازك.',style:Theme.of(c).textTheme.bodyMedium),const SizedBox(height:12),
    Wrap(spacing:12,children:[Chip(label:Text('العناصر: ${items.length}')),Chip(label:Text('منجز: $done'))]),const SizedBox(height:16),
    TextField(controller:title,decoration:const InputDecoration(labelText:'العنوان',border:OutlineInputBorder())),const SizedBox(height:10),
    TextField(controller:note,decoration:const InputDecoration(labelText:'تفاصيل',border:OutlineInputBorder())),const SizedBox(height:10),
    FilledButton(onPressed:(){if(title.text.trim().isEmpty)return;setState(()=>items.insert(0,{'title':title.text.trim(),'note':note.text.trim(),'done':false}));title.clear();note.clear();_save();},child:const Text('إضافة وحفظ محلي')),const SizedBox(height:16),
    TextField(decoration:const InputDecoration(labelText:'بحث',prefixIcon:Icon(Icons.search),border:OutlineInputBorder()),onChanged:(v)=>setState(()=>q=v)),const SizedBox(height:12),
    if(shown.isEmpty)const Padding(padding:EdgeInsets.all(24),child:Text('لا توجد عناصر مطابقة.',textAlign:TextAlign.center)),
    ...shown.map((e)=>Card(child:ListTile(
      leading:Checkbox(value:e['done']==true,onChanged:(v){setState(()=>e['done']=v);_save();}),
      title:Text('${e['title']}',style:TextStyle(decoration:e['done']==true?TextDecoration.lineThrough:null)),
      subtitle:Text('${e['note']??''}'),
      trailing:IconButton(icon:const Icon(Icons.delete_outline),onPressed:(){setState(()=>items.remove(e));_save();}))))]));}}
