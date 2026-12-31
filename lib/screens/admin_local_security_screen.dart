import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/local_security_service.dart';
import '../services/intelligent_diary_service.dart';
import '../theme/app_theme.dart';
import 'admin_home_screen.dart';

class AdminLocalSecurityScreen extends StatefulWidget {
  AdminLocalSecurityScreen({super.key});
  @override
  State<AdminLocalSecurityScreen> createState() => _AdminLocalSecurityScreenState();
}
class _AdminLocalSecurityScreenState extends State<AdminLocalSecurityScreen> {
  final security=LocalSecurityService.instance;
  final otp=TextEditingController(), recovery=TextEditingController();
  bool loading=true, configured=false, bio=false, totp=false, bioAvailable=false, busy=false, recoveryMode=false;
  String? secret, error;
  String get email=>FirebaseAuth.instance.currentUser?.email??'Admin';
  @override
  void initState(){super.initState();_load();}
  @override
  void dispose(){otp.dispose();recovery.dispose();super.dispose();}
  Future<void> _load() async {
    final c=await security.isConfigured('admin'), b=await security.hasBiometric('admin'), t=await security.hasTotp('admin'), a=await security.canUseBiometrics();
    if(!mounted)return; setState(() { loading=false;configured=c;bio=b;totp=t;bioAvailable=a; });
  }
  void _enter()=>Navigator.of(context).pushReplacement(MaterialPageRoute(builder:(_)=>AdminHomeScreen()));
  Future<void> _setup() async {
    setState(() { busy=true;error=null; });
    try{
      if(bio && !await security.canUseBiometrics()) throw StateError('इस फोन में बायोमेट्रिक उपलब्ध नहीं है।');
      if(totp && (secret==null || !security.verifyTotp(secret!,otp.text))) throw StateError('Authenticator का 6 अंकों का कोड सही नहीं है।');
      final codes=await security.save(scope:'admin',biometric:bio,secret:totp?secret:null);
      if(!mounted)return;
      await showDialog<void>(context:context,barrierDismissible:false,builder:(ctx)=>AlertDialog(
        title:Text('रिकवरी कोड सुरक्षित रखें'),
        content:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('ये कोड केवल अभी दिखेंगे। सुरक्षित जगह लिख लें। हर कोड एक बार ही चलेगा।'),
          SizedBox(height:12),SelectableText(codes.join('\n'),style:TextStyle(fontWeight:FontWeight.bold,height:1.7)),
        ])),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text('कोड सुरक्षित कर लिए'))],
      ));
      if(mounted)_enter();
    }catch(e){
      await IntelligentDiaryService.instance.record(
        action: 'Admin additional security setup failed',
        how: 'Local secure security setup validation / save',
        why: 'Admin account की अतिरिक्त सुरक्षा सेट करना',
        result: e.toString(), status: 'failed', workDone: 0, workRemaining: 1);
      if(mounted)setState(()=>error=e.toString().replaceFirst('Bad state: ',''));
    }
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> _bioLogin() async {
    setState(() { busy=true;error=null; }); final ok=await security.authenticate();
    if(!mounted)return; setState(()=>busy=false);
    if(ok)_enter();else setState(()=>error='बायोमेट्रिक पूरा नहीं हुआ। दूसरा तरीका चुनें।');
  }
  Future<void> _otpLogin() async {
    setState(() { busy=true;error=null; }); final s=await security.secret('admin');
    final ok=s!=null&&security.verifyTotp(s,otp.text);
    if(!mounted)return;setState(()=>busy=false);
    if(ok)_enter();else setState(()=>error='Authenticator कोड गलत है।');
  }
  Future<void> _recoveryLogin() async {
    setState(() { busy=true;error=null; }); final ok=await security.verifyRecovery('admin',recovery.text);
    if(!mounted)return;setState(()=>busy=false);
    if(ok)_enter();else setState(()=>error='बैकअप कोड गलत है या इस्तेमाल हो चुका है।');
  }
  @override
  Widget build(BuildContext context){
    if(loading)return Scaffold(body:Center(child:CircularProgressIndicator()));
    return configured?_verifyScreen():_setupScreen();
  }
  Widget _setupScreen()=>Scaffold(
    backgroundColor:AppTheme.adaptiveSurfaceColor,appBar:AppBar(title:Row(children:[BrandEmblem(size:30),const SizedBox(width:9),const Expanded(child:Text('एडमिन अतिरिक्त सुरक्षा',maxLines:1,overflow:TextOverflow.ellipsis))])),
    body:SafeArea(child:ListView(padding:const EdgeInsets.all(20),children:[
      Icon(Icons.shield_rounded,size:58,color:AppTheme.emerald),
      SizedBox(height:10),
      Text('कम-से-कम एक तरीका चुनें',textAlign:TextAlign.center,style:TextStyle(fontSize:22,fontWeight:FontWeight.bold,color:AppTheme.adaptiveTextColor(AppTheme.forest))),
      Text('Google पहचान के बाद नीचे उपलब्ध तरीकों में से कोई एक पर्याप्त होगा। बैकअप कोड अपने-आप बनेंगे。',textAlign:TextAlign.center),
      SwitchListTile(value:bio,onChanged:bioAvailable?(v)=>setState(()=>bio=v):null,title:Text('फिंगरप्रिंट / फेस लॉक'),subtitle:Text(bioAvailable?'इस फोन में उपलब्ध':'इस फोन में उपलब्ध नहीं')),
      SwitchListTile(value:totp,onChanged:(v){setState(() { totp=v;secret=v?(secret??security.newSecret()):secret; });},title:Text('Google Authenticator'),subtitle:Text('QR स्कैन कर 6 अंकों का कोड इस्तेमाल करें')),
      if(totp&&secret!=null)...[
        Center(child:QrImageView(data:security.qrUri(secret!,email),size:190)),
        Text('Authenticator में QR स्कैन करें। मैनुअल सेटअप Key:',textAlign:TextAlign.center),
        SelectableText(secret!,textAlign:TextAlign.center,style:TextStyle(fontWeight:FontWeight.bold)),
        TextField(controller:otp,keyboardType:TextInputType.number,maxLength:6,decoration:InputDecoration(labelText:'6 अंकों का कोड')),
      ],
      if(error!=null)Text(error!,style:TextStyle(color:Colors.red)),
      ElevatedButton(onPressed:busy?null:_setup,child:Text(busy?'सेव हो रहा है…':'सुरक्षा सेटअप पूरा करें')),
      Text('फोन बदलने या ऐप डेटा मिटने पर स्थानीय सुरक्षा सेटिंग खो सकती है।',textAlign:TextAlign.center,style:TextStyle(fontSize:12,color:AppTheme.adaptiveTextColor(AppTheme.muted))),
    ])));
  Widget _verifyScreen()=>Scaffold(
    backgroundColor:AppTheme.adaptiveSurfaceColor,appBar:AppBar(title:Row(children:[BrandEmblem(size:30),const SizedBox(width:9),const Expanded(child:Text('एडमिन सुरक्षा जाँच',maxLines:1,overflow:TextOverflow.ellipsis))])),
    body:SafeArea(child:ListView(padding:const EdgeInsets.all(22),children:[
      Icon(Icons.verified_user_rounded,size:58,color:AppTheme.emerald),
      SizedBox(height:12),
      Text('किसी एक तरीके से प्रवेश करें',textAlign:TextAlign.center,style:TextStyle(fontSize:22,fontWeight:FontWeight.bold,color:AppTheme.adaptiveTextColor(AppTheme.forest))),
      Text('Google पहचान जाँची जा चुकी है। उपलब्ध विकल्पों में से कोई एक चुनें।',textAlign:TextAlign.center),
      SizedBox(height:18),
      if(bio)ElevatedButton.icon(onPressed:busy?null:_bioLogin,icon:Icon(Icons.fingerprint),label:Text('फिंगरप्रिंट / फेस लॉक')),
      if(totp)...[
        TextField(controller:otp,keyboardType:TextInputType.number,maxLength:6,decoration:InputDecoration(labelText:'Google Authenticator कोड')),
        OutlinedButton(onPressed:busy?null:_otpLogin,child:Text('Authenticator से प्रवेश')),
      ],
      TextButton(onPressed:()=>setState(()=>recoveryMode=!recoveryMode),child:Text('बैकअप कोड इस्तेमाल करें')),
      if(recoveryMode)...[
        TextField(controller:recovery,textCapitalization:TextCapitalization.characters,decoration:InputDecoration(labelText:'एक बार इस्तेमाल होने वाला बैकअप कोड')),
        OutlinedButton(onPressed:busy?null:_recoveryLogin,child:Text('बैकअप कोड से प्रवेश')),
      ],
      if(error!=null)Text(error!,textAlign:TextAlign.center,style:TextStyle(color:Colors.red)),
      if(busy)Center(child:CircularProgressIndicator()),
    ])));
}
