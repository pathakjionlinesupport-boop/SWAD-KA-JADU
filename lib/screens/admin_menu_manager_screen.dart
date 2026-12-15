import 'package:flutter/material.dart';
import '../services/menu_item_store.dart';
import '../theme/app_theme.dart';
class AdminMenuManagerScreen extends StatefulWidget {const AdminMenuManagerScreen({super.key}); @override State<AdminMenuManagerScreen> createState()=>_AdminMenuManagerScreenState();}
class _AdminMenuManagerScreenState extends State<AdminMenuManagerScreen>{
 bool loading=true;
 static const cats={'breakfast':'इंडियन नाश्ता','indian':'इंडियन फूड','fast_food':'फास्ट फूड','chinese':'चाइनीज','south_indian':'साउथ इंडियन','snacks':'स्नैक्स'};
 @override void initState(){super.initState();_load();}
 Future<void> _load()async{await MenuItemStore.instance.load();if(mounted)setState(()=>loading=false);}
 Future<void> _edit([MenuItem? old])async{
 final name=TextEditingController(text:old?.name??''),desc=TextEditingController(text:old?.description??''),price=TextEditingController(text:old?.price.toStringAsFixed(2)??'');
 final key=GlobalKey<FormState>();String cat=old?.categoryId??'breakfast';
 final ok=await showDialog<bool>(context:context,builder:(dc)=>StatefulBuilder(builder:(context,refresh)=>AlertDialog(
 title:Text(old==null?'मेन्यू आइटम जोड़ें':'मेन्यू आइटम बदलें'),
 content:Form(key:key,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
 TextFormField(controller:name,maxLength:60,decoration:const InputDecoration(labelText:'खाने का नाम'),validator:(v)=>v==null||v.trim().isEmpty?'नाम जरूरी है':null),
 TextFormField(controller:desc,maxLength:180,maxLines:2,decoration:const InputDecoration(labelText:'विवरण (वैकल्पिक)')),
 DropdownButtonFormField<String>(value:cat,decoration:const InputDecoration(labelText:'कैटेगरी'),items:cats.entries.map((e)=>DropdownMenuItem(value:e.key,child:Text(e.value))).toList(),onChanged:(v)=>refresh(()=>cat=v??cat)),
 TextFormField(controller:price,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'कीमत (₹)'),validator:(v){final n=double.tryParse(v??'');return n==null||n<=0?'सही कीमत डालें':null;})
 ]))),
 actions:[TextButton(onPressed:()=>Navigator.pop(dc,false),child:const Text('रद्द करें')),ElevatedButton(onPressed:(){if(key.currentState!.validate())Navigator.pop(dc,true);},child:const Text('सेव करें'))]
 )));
 if(ok==true){final item=MenuItem(id:old?.id??DateTime.now().microsecondsSinceEpoch.toString(),name:name.text.trim(),description:desc.text.trim(),categoryId:cat,price:double.parse(price.text),available:old?.available??true);if(old==null){await MenuItemStore.instance.add(item);}else{await MenuItemStore.instance.update(item);}if(mounted)setState((){});}
 name.dispose();desc.dispose();price.dispose();
 }
 Future<void> _delete(MenuItem item)async{final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('आइटम हटाएँ?'),content:Text('“${item.name}” हट जाएगा।'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('रद्द करें')),TextButton(onPressed:()=>Navigator.pop(c,true),child:const Text('हटाएँ'))]));if(yes==true){await MenuItemStore.instance.delete(item.id);if(mounted)setState((){});}}
 @override Widget build(BuildContext context){final items=MenuItemStore.instance.items.value;return Scaffold(appBar:AppBar(title:const Text('OWNER MENU MANAGER')),floatingActionButton:FloatingActionButton.extended(onPressed:_edit,icon:const Icon(Icons.add),label:const Text('आइटम जोड़ें')),body:loading?const Center(child:CircularProgressIndicator()):items.isEmpty?ListView(padding:const EdgeInsets.all(24),children:const [SizedBox(height:65),Icon(Icons.restaurant_menu,size:58,color:AppTheme.gold),SizedBox(height:14),Text('अभी मेन्यू खाली है',textAlign:TextAlign.center,style:TextStyle(fontSize:19,fontWeight:FontWeight.bold,color:AppTheme.forest)),SizedBox(height:8),Text('अपने असली खाने के नाम और सही कीमतें जोड़ें। सेव करने के बाद उपलब्ध आइटम ग्राहक स्क्रीन पर दिखेंगे।',textAlign:TextAlign.center)]):ListView(padding:const EdgeInsets.fromLTRB(16,16,16,90),children:[Card(child:Padding(padding:const EdgeInsets.all(14),child:Text('कुल आइटम: ${items.length} · उपलब्ध: ${items.where((e)=>e.available).length}',style:const TextStyle(fontWeight:FontWeight.bold,color:AppTheme.forest)))),...items.map((item)=>Card(child:Column(children:[ListTile(title:Text(item.name,style:const TextStyle(fontWeight:FontWeight.bold)),subtitle:Text('${cats[item.categoryId]} · ₹${item.price.toStringAsFixed(2)}${item.description.isEmpty?'':'\n${item.description}'}'),isThreeLine:item.description.isNotEmpty,trailing:PopupMenuButton<String>(onSelected:(v){if(v=='edit')_edit(item);if(v=='delete')_delete(item);},itemBuilder:(_)=>const [PopupMenuItem(value:'edit',child:Text('बदलें')),PopupMenuItem(value:'delete',child:Text('हटाएँ'))])),SwitchListTile(dense:true,title:const Text('ग्राहकों को उपलब्ध दिखाएँ'),value:item.available,activeColor:AppTheme.emerald,onChanged:(v)async{await MenuItemStore.instance.update(item.copyWith(available:v));if(mounted)setState((){});})])))]));}
}