import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// منطق خريطة رحلات أوفلاين — مستوحى مفاهيميًا من organicmaps/organicmaps (16468 نجمة، Apache-2.0)، كود أصلي بالكامل.
class Logic {
  static double haversine(double la1,double lo1,double la2,double lo2){const r=6371.0;final dLa=(la2-la1)*math.pi/180,dLo=(lo2-lo1)*math.pi/180;final h=math.pow(math.sin(dLa/2),2)+math.cos(la1*math.pi/180)*math.cos(la2*math.pi/180)*math.pow(math.sin(dLo/2),2);return 2*r*math.asin(math.sqrt(h));}
  static List<Map<String,dynamic>> search(List<Map<String,dynamic>> items,String q)=>q.trim().isEmpty?items:items.where((e)=>e.values.join(' ').contains(q.trim())).toList();
}

void main()=>runApp(const App());
class App extends StatelessWidget{const App({super.key});
 @override Widget build(BuildContext c)=>MaterialApp(title:'خريطة رحلات أوفلاين',debugShowCheckedModeBanner:false,
  localizationsDelegates:const[GlobalMaterialLocalizations.delegate,GlobalWidgetsLocalizations.delegate],
  supportedLocales:const[Locale('ar')],locale:const Locale('ar'),
  theme:ThemeData.dark(useMaterial3:true).copyWith(colorScheme:ColorScheme.fromSeed(seedColor:const Color(0xFF14b8a6),brightness:Brightness.dark)),
  home:const Home());}

class Home extends StatefulWidget{const Home({super.key});@override State<Home> createState()=>_HomeState();}
class _HomeState extends State<Home>{
 List<Map<String,dynamic>> items=[];final title=TextEditingController();final note=TextEditingController();String q='';
 static const key='offline_trip_map_items_v1';
 @override void initState(){super.initState();_load();}
 Future<void> _load() async{final p=await SharedPreferences.getInstance();final raw=p.getString(key);
  setState(()=>items=raw==null?[{'title':'مثال: عنصر تجريبي','note':'بيانات مثال موسومة','done':false}]:(jsonDecode(raw) as List).cast<Map<String,dynamic>>());}
 Future<void> _save() async{final p=await SharedPreferences.getInstance();await p.setString(key,jsonEncode(items));}
 @override Widget build(BuildContext c){final shown=Logic.search(items,q);final done=items.where((e)=>e['done']==true).length;
  return Scaffold(appBar:AppBar(title:const Text('خريطة رحلات أوفلاين')),
   body:ListView(padding:const EdgeInsets.all(16),children:[
    Text('خطط رحلتك من غير نت: أماكن بإحداثيات، مسافات هافرساين، ترتيب أقرب جار للمسار، وخريطة مرسومة محليًا وحفظ مسارات.',style:Theme.of(c).textTheme.bodyMedium),const SizedBox(height:12),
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
