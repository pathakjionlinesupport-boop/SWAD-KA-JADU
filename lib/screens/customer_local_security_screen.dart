import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/local_security_service.dart';
import '../theme/app_theme.dart';
import '../utils/service_localization.dart';
import 'customer_services_screen.dart';

class CustomerSecurityGate extends StatefulWidget {
  CustomerSecurityGate({super.key, required this.child});
  final Widget child;
  @override
  State<CustomerSecurityGate> createState() => _CustomerSecurityGateState();
}
class _CustomerSecurityGateState extends State<CustomerSecurityGate> {
  late Future<bool> _configured;
  String get _scope => 'customer_${FirebaseAuth.instance.currentUser?.uid ?? 'local'}';
  @override
  void initState() { super.initState(); _configured = LocalSecurityService.instance.isConfigured(_scope); }
  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: _configured,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) return Scaffold(body: Center(child: CircularProgressIndicator()));
      if (snapshot.data != true) return widget.child;
      return CustomerLocalSecurityScreen(scope: _scope, asGate: true);
    },
  );
}

class CustomerLocalSecurityScreen extends StatefulWidget {
  CustomerLocalSecurityScreen({super.key, required this.scope, this.asGate = false});
  final String scope;
  final bool asGate;
  @override
  State<CustomerLocalSecurityScreen> createState() => _CustomerLocalSecurityScreenState();
}
class _CustomerLocalSecurityScreenState extends State<CustomerLocalSecurityScreen> {
  final security = LocalSecurityService.instance;
  final otp = TextEditingController(), recovery = TextEditingController();
  bool loading=true, configured=false, bio=false, totp=false, bioAvailable=false, busy=false, recoveryMode=false;
  String? secret, error;
  String get email => FirebaseAuth.instance.currentUser?.email ?? 'Customer';
  @override
  void initState(){super.initState();_load();}
  @override
  void dispose(){otp.dispose();recovery.dispose();super.dispose();}
  Future<void> _load() async {
    final c=await security.isConfigured(widget.scope), b=await security.hasBiometric(widget.scope), t=await security.hasTotp(widget.scope), a=await security.canUseBiometrics();
    if(!mounted)return;setState(() { loading=false;configured=c;bio=b;totp=t;bioAvailable=a; });
  }
  void _done(){if(!mounted)return;if(widget.asGate){Navigator.of(context).pushReplacement(MaterialPageRoute(builder:(_)=>const CustomerServicesScreen()));}else{Navigator.of(context).pop();}}
  Future<void> _save() async {
    setState(() { busy=true;error=null; });
    try{
      if(!bio&&!totp)throw StateError('कम-से-कम एक सुरक्षा तरीका चुनें।');
      if(bio&&!await security.canUseBiometrics())throw StateError('इस फोन में बायोमेट्रिक उपलब्ध नहीं है।');
      if(totp&&(secret==null||!security.verifyTotp(secret!,otp.text)))throw StateError('Authenticator का 6 अंकों का कोड सही नहीं है।');
      final codes=await security.save(scope:widget.scope,biometric:bio,secret:totp?secret:null);
      if(!mounted)return;
      await showDialog<void>(context:context,barrierDismissible:false,builder:(ctx)=>AlertDialog(
        title:Text(serviceText(ctx,'रिकवरी कोड सुरक्षित रखें')),
        content:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(serviceText(ctx,'ये कोड केवल अभी दिखेंगे। इन्हें सुरक्षित जगह लिख लें। हर कोड एक बार ही चलेगा।')),
          SizedBox(height:12),SelectableText(codes.join('\n'),style:TextStyle(fontWeight:FontWeight.bold,height:1.7)),
        ])),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(serviceText(ctx,'कोड सुरक्षित कर लिए')))],
      ));
      _done();
    }catch(e){if(mounted)setState(()=>error=e.toString().replaceFirst('Bad state: ',''));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> _verifyBio() async {
    setState(() { busy=true;error=null; });final ok=await security.authenticate();
    if(!mounted)return;setState(()=>busy=false);if(ok)_done();else setState(()=>error='बायोमेट्रिक पूरा नहीं हुआ। दूसरा तरीका चुनें।');
  }
  Future<void> _verifyOtp() async {
    setState(() { busy=true;error=null; });final s=await security.secret(widget.scope);final ok=s!=null&&security.verifyTotp(s,otp.text);
    if(!mounted)return;setState(()=>busy=false);if(ok)_done();else setState(()=>error='Authenticator कोड गलत है।');
  }
  Future<void> _verifyRecovery() async {
    setState(() { busy=true;error=null; });final ok=await security.verifyRecovery(widget.scope,recovery.text);
    if(!mounted)return;setState(()=>busy=false);if(ok)_done();else setState(()=>error='बैकअप कोड गलत है या पहले इस्तेमाल हो चुका है।');
  }
  Future<void> _disable() async {
    final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(serviceText(ctx,'ग्राहक सुरक्षा बंद करें?')),
      content:Text(serviceText(ctx,'इसके बाद ऐप खोलने पर अतिरिक्त स्थानीय सत्यापन नहीं माँगा जाएगा।')),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(serviceText(ctx,'नहीं'))),TextButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(serviceText(ctx,'बंद करें')))],
    ));
    if(yes==true){await security.clear(widget.scope);if(mounted)Navigator.pop(context);}
  }
  @override
  Widget build(BuildContext context){
    if(loading)return Scaffold(body:Center(child:CircularProgressIndicator()));
    if(configured)return _verifyScreen();
    return _setupScreen();
  }
  Widget _setupScreen()=>Scaffold(
    backgroundColor:AppTheme.adaptiveSurfaceColor,appBar:AppBar(title:Text(serviceText(context,'ग्राहक सुरक्षा सेटिंग'))),
    body:SafeArea(child:ListView(padding:const EdgeInsets.all(20),children:[
      Icon(Icons.shield_rounded,size:54,color:AppTheme.emerald),
      Text(serviceText(context,'अपनी सुविधा से सुरक्षा चुनें'),textAlign:TextAlign.center,style:TextStyle(fontSize:21,fontWeight:FontWeight.bold,color:AppTheme.adaptiveTextColor(AppTheme.forest))),
      Text(serviceText(context,'यह वैकल्पिक है। ग्राहक ईमेल लॉगिन और ऑर्डर पर कोई बदलाव नहीं होगा.'),textAlign:TextAlign.center),
      SwitchListTile(value:bio,onChanged:bioAvailable?(v)=>setState(()=>bio=v):null,title:Text(serviceText(context,'फिंगरप्रिंट / फेस लॉक')),subtitle:Text(serviceText(context,bioAvailable?'इस फोन में उपलब्ध':'इस फोन में उपलब्ध नहीं'))),
      SwitchListTile(value:totp,onChanged:(v)=>setState(() { totp=v; secret=v?(secret??security.newSecret()):secret; }),title:Text('Google Authenticator')),
      if(totp&&secret!=null)...[
        Center(child:QrImageView(data:security.qrUri(secret!,email),size:180)),
        Text(serviceText(context,'Authenticator ऐप से QR स्कैन करें। मैनुअल Key:'),textAlign:TextAlign.center),
        SelectableText(secret!,textAlign:TextAlign.center),
        TextField(controller:otp,keyboardType:TextInputType.number,maxLength:6,decoration:InputDecoration(labelText:serviceText(context,'6 अंकों का कोड'))),
      ],
      if(error!=null)Text(error!,style:TextStyle(color:Colors.red)),
      ElevatedButton(onPressed:busy?null:_save,child:Text(serviceText(context,busy?'सेव हो रहा है…':'सुरक्षा चालू करें'))),
      Text(serviceText(context,'रिकवरी कोड बैकअप होंगे। फोन बदलने या ऐप डेटा मिटने पर स्थानीय सेटिंग खो सकती है.'),textAlign:TextAlign.center,style:TextStyle(fontSize:12,color:AppTheme.adaptiveTextColor(AppTheme.muted))),
    ])));
  Widget _verifyScreen()=>Scaffold(
    backgroundColor:AppTheme.adaptiveSurfaceColor,appBar:AppBar(title:Text(serviceText(context,'ग्राहक सुरक्षा जाँच'))),
    body:SafeArea(child:ListView(padding:const EdgeInsets.all(22),children:[
      Icon(Icons.verified_user_rounded,size:54,color:AppTheme.emerald),
      Text(serviceText(context,'किसी एक तरीके से प्रवेश करें'),textAlign:TextAlign.center,style:TextStyle(fontSize:21,fontWeight:FontWeight.bold,color:AppTheme.adaptiveTextColor(AppTheme.forest))),
      if(bio)ElevatedButton.icon(onPressed:busy?null:_verifyBio,icon:Icon(Icons.fingerprint),label:Text(serviceText(context,'फिंगरप्रिंट / फेस लॉक'))),
      if(totp)...[
        TextField(controller:otp,keyboardType:TextInputType.number,maxLength:6,decoration:InputDecoration(labelText:serviceText(context,'Google Authenticator कोड'))),
        OutlinedButton(onPressed:busy?null:_verifyOtp,child:Text(serviceText(context,'Authenticator से प्रवेश'))),
      ],
      TextButton(onPressed:()=>setState(()=>recoveryMode=!recoveryMode),child:Text(serviceText(context,'बैकअप कोड इस्तेमाल करें'))),
      if(recoveryMode)...[
        TextField(controller:recovery,textCapitalization:TextCapitalization.characters,decoration:InputDecoration(labelText:serviceText(context,'एक बार इस्तेमाल होने वाला बैकअप कोड'))),
        OutlinedButton(onPressed:busy?null:_verifyRecovery,child:Text(serviceText(context,'बैकअप कोड से प्रवेश'))),
      ],
      if(!widget.asGate)TextButton(onPressed:_disable,child:Text(serviceText(context,'ग्राहक सुरक्षा बंद करें'))),
      if(error!=null)Text(error!,textAlign:TextAlign.center,style:TextStyle(color:Colors.red)),
      if(busy)Center(child:CircularProgressIndicator()),
    ])));
}
