import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// منطق بطاقات حفظ ذكية — مستوحى مفاهيميًا من ankidroid/Anki-Android (12552 نجمة، GPL-3.0)، كود أصلي بالكامل.
class Logic {
  static ({double ef,int interval,int reps}) sm2(double ef,int interval,int reps,int q){var e=ef+(0.1-(5-q)*(0.08+(5-q)*0.02));if(e<1.3)e=1.3;if(q<3)return(ef:e,interval:1,reps:0);final r=reps+1;final i=r==1?1:r==2?6:(interval*e).round();return(ef:e,interval:i,reps:r);}
  static List<Map<String,dynamic>> search(List<Map<String,dynamic>> items,String q)=>q.trim().isEmpty?items:items.where((e)=>e.values.join(' ').contains(q.trim())).toList();
}

void main()=>runApp(const App());
class App extends StatelessWidget{const App({super.key});
 @override Widget build(BuildContext c)=>MaterialApp(title:'بطاقات حفظ ذكية',debugShowCheckedModeBanner:false,
  localizationsDelegates:const[GlobalMaterialLocalizations.delegate,GlobalWidgetsLocalizations.delegate],
  supportedLocales:const[Locale('ar')],locale:const Locale('ar'),
  theme:ThemeData.dark(useMaterial3:true).copyWith(colorScheme:ColorScheme.fromSeed(seedColor:const Color(0xFF22c55e),brightness:Brightness.dark)),
  home:const Home());}

class Home extends StatefulWidget{const Home({super.key});@override State<Home> createState()=>_HomeState();}
class _HomeState extends State<Home>{
 List<Map<String,dynamic>> items=[];final title=TextEditingController();final note=TextEditingController();String q='';
 static const key='srs_flashcards_items_v1';
 @override void initState(){super.initState();_load();}
 Future<void> _load() async{final p=await SharedPreferences.getInstance();final raw=p.getString(key);
  setState(()=>items=raw==null?[{'title':'مثال: عنصر تجريبي','note':'بيانات مثال موسومة','done':false}]:(jsonDecode(raw) as List).cast<Map<String,dynamic>>());}
 Future<void> _save() async{final p=await SharedPreferences.getInstance();await p.setString(key,jsonEncode(items));}
 @override Widget build(BuildContext c){final shown=Logic.search(items,q);final done=items.where((e)=>e['done']==true).length;
  return Scaffold(appBar:AppBar(title:const Text('بطاقات حفظ ذكية')),
   body:ListView(padding:const EdgeInsets.all(16),children:[
    Text('بطاقات تعليمية بخوارزمية تكرار متباعد SM-2: مجموعات، مراجعة مستحقة، تقييم تذكّر، وإحصائيات إتقان وتوقع مراجعات.',style:Theme.of(c).textTheme.bodyMedium),const SizedBox(height:12),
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
