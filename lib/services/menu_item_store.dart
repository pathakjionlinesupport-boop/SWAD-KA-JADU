import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
class MenuItem {
 const MenuItem({required this.id,required this.name,required this.description,required this.categoryId,required this.price,this.available=true});
 final String id,name,description,categoryId; final double price; final bool available;
 MenuItem copyWith({String? name,String? description,String? categoryId,double? price,bool? available})=>MenuItem(id:id,name:name??this.name,description:description??this.description,categoryId:categoryId??this.categoryId,price:price??this.price,available:available??this.available);
 Map<String,dynamic> toJson()=>{'id':id,'name':name,'description':description,'categoryId':categoryId,'price':price,'available':available};
 factory MenuItem.fromJson(Map<String,dynamic> j)=>MenuItem(id:j['id'] as String,name:j['name'] as String,description:j['description'] as String? ?? '',categoryId:j['categoryId'] as String,price:(j['price'] as num).toDouble(),available:j['available'] as bool? ?? true);
}
class MenuItemStore {
 MenuItemStore._(); static final instance=MenuItemStore._(); static const _storage=FlutterSecureStorage(); static const _key='swad_owner_menu_items_v1';
 final items=ValueNotifier<List<MenuItem>>([]); bool _loaded=false;
 Future<void> load() async {if(_loaded)return; try{final raw=await _storage.read(key:_key);if(raw!=null&&raw.isNotEmpty){items.value=(jsonDecode(raw) as List<dynamic>).map((e)=>MenuItem.fromJson(e as Map<String,dynamic>)).toList();}}catch(_){items.value=[];} _loaded=true;}
 Future<void> _save() async=>_storage.write(key:_key,value:jsonEncode(items.value.map((e)=>e.toJson()).toList()));
 Future<void> add(MenuItem item) async {items.value=[...items.value,item];await _save();}
 Future<void> update(MenuItem item) async {items.value=items.value.map((e)=>e.id==item.id?item:e).toList();await _save();}
 Future<void> delete(String id) async {items.value=items.value.where((e)=>e.id!=id).toList();await _save();}
}