import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'gemini_api_service.dart';

/// Gemini suggests candidates; only an authenticated admin can disclose contacts or confirm.
class GeminiMatchingService {
  GeminiMatchingService._();
  static final instance = GeminiMatchingService._();
  final _db = FirebaseFirestore.instance;

  Future<int> runBatch() async {
    var count = 0;
    final requests = await _db.collection('specialServiceBookings').where('bookingStatus', isEqualTo: 'pending').limit(60).get();
    final workers = await _db.collection('serviceWorkers').where('status', isEqualTo: 'approved').limit(120).get();
    for (final request in requests.docs) {
      final r = request.data();
      final category = (r['serviceCategory'] ?? r['workType'] ?? '').toString();
      final candidates = workers.docs.where((w) => w.data()['category'] == category && w.data()['uid'] != r['uid']).toList();
      final fresh = <QueryDocumentSnapshot<Map<String,dynamic>>>[];
      for (final c in candidates) { if (!await _exists('service', request.id, c.id)) fresh.add(c); }
      if (fresh.isEmpty) continue;
      final result = await _choose('service', {
        'category': category, 'requestedWork': r['workType'] ?? category,
        'description': r['description'] ?? '',
        'date': _date(r['preferredDate']), 'area': r['serviceAddress'] ?? '',
      }, fresh.map((c) => {'id':c.id,'skills':c.data()['skills'] ?? '',
        'experience':c.data()['experienceYears'] ?? 0,'area':c.data()['serviceArea'] ?? '',
        'rate':c.data()['expectedRate'] ?? ''}).toList());
      if (result == null) continue;
      final id = result['candidateId']?.toString();
      if (!fresh.any((c) => c.id == id)) continue;
      await _save('service', request.id, id!, result); count++;
    }

    final profiles = await _db.collection('marriageProfiles').where('status', isEqualTo: 'approved').limit(120).get();
    final brides = profiles.docs.where((p) => p.data()['profileType'] == 'वधू').toList();
    final grooms = profiles.docs.where((p) => p.data()['profileType'] == 'वर').toList();
    for (final bride in brides) {
      final fresh = <QueryDocumentSnapshot<Map<String,dynamic>>>[];
      for (final groom in grooms) {
        if (bride.data()['uid'] != groom.data()['uid'] && !await _exists('marriage', bride.id, groom.id)) fresh.add(groom);
      }
      if (fresh.isEmpty) continue;
      Map<String,dynamic> profile(Map<String,dynamic> d) => {
        'age':d['age'] ?? '', 'education':d['education'] ?? '',
        'profession':d['profession'] ?? '', 'city':d['city'] ?? '', 'about':d['about'] ?? '',
      };
      final result = await _choose('marriage', profile(bride.data()),
        fresh.map((g) => {'id':g.id,...profile(g.data())}).toList());
      if (result == null) continue;
      final id = result['candidateId']?.toString();
      if (!fresh.any((g) => g.id == id)) continue;
      await _save('marriage', bride.id, id!, result); count++;
    }
    return count;
  }

  String _date(dynamic v) => v is Timestamp ? v.toDate().toIso8601String() : '';
  Future<bool> _exists(String type,String a,String b) async {
    final q = await _db.collection('matchingDrafts').where('serviceType',isEqualTo:type).where('sourceAId',isEqualTo:a).where('sourceBId',isEqualTo:b).limit(1).get();
    if(q.docs.isNotEmpty) return true;
    final reverse = await _db.collection('matchingDrafts').where('serviceType',isEqualTo:type).where('sourceAId',isEqualTo:b).where('sourceBId',isEqualTo:a).limit(1).get();
    return reverse.docs.isNotEmpty;
  }
  Future<Map<String,dynamic>?> _choose(String type,Map<String,dynamic> request,List<Map<String,dynamic>> candidates) async {
    final prompt = '''
आप SWAD KA JADU के मिलान विश्लेषक हैं। प्रकार: $type
पहली प्रोफाइल/जरूरत: ${jsonEncode(request)}
उम्मीदवार: ${jsonEncode(candidates)}
केवल दिए गए तथ्यों पर सबसे उपयुक्त एक उम्मीदवार चुनें। स्पष्ट मेल न हो तो NO_MATCH।
वर-वधू में केवल विपरीत profileType पहले से सुनिश्चित है। कोई निजी जानकारी अनुमान से न बनाएं।
केवल JSON दें: {"candidateId":"उम्मीदवार की exact id या NO_MATCH","reason":"हिंदी में स्पष्ट कारण","matchedCriteria":["मेल"],"gaps":["कमी"],"confidence":"high|medium|low"}
आप किसी को संपर्क, संदेश, बुकिंग या स्वीकृति नहीं देंगे।''';
    final answer = await GeminiApiService.instance.sendTextOnlyMessage(prompt);
    final a=answer.indexOf('{'), b=answer.lastIndexOf('}');
    if(a<0||b<=a) return null;
    try {
      final v=jsonDecode(answer.substring(a,b+1));
      if(v is! Map || v['candidateId']==null || v['candidateId']=='NO_MATCH' || (v['reason']??'').toString().trim().isEmpty) return null;
      return Map<String,dynamic>.from(v);
    } catch (_) { return null; }
  }
  Future<void> _save(String type,String a,String b,Map<String,dynamic> v) async {
    await _db.collection('matchingDrafts').add({
      'serviceType':type,'sourceAId':a,'sourceBId':b,'candidateId':b,
      'reason':v['reason'],'matchedCriteria':v['matchedCriteria'] is List?v['matchedCriteria']:[],
      'gaps':v['gaps'] is List?v['gaps']:[],'confidence':v['confidence']??'medium',
      'status':'pending','createdAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp(),
    });
  }
  Future<Map<String,dynamic>> loadParties(Map<String,dynamic> d) async {
    final marriage=d['serviceType']=='marriage';
    final a=await _db.collection(marriage?'marriageProfiles':'specialServiceBookings').doc(d['sourceAId']).get();
    final b=await _db.collection(marriage?'marriageProfiles':'serviceWorkers').doc(d['sourceBId']).get();
    if(!a.exists||!b.exists) throw Exception('एक पक्ष का रिकॉर्ड उपलब्ध नहीं है।');
    return {'a':a.data()!,'b':b.data()!};
  }
  Future<void> reject(String id) => _db.collection('matchingDrafts').doc(id).update({'status':'rejected','updatedAt':FieldValue.serverTimestamp()});
  Future<void> accept(String id,Map<String,dynamic> d,Map<String,dynamic> parties) async {
    final a=parties['a'] as Map<String,dynamic>, b=parties['b'] as Map<String,dynamic>;
    final auid=(a['uid']??'').toString(), buid=(b['uid']??'').toString();
    if(auid.isEmpty||buid.isEmpty||auid==buid) throw Exception('दोनों पक्षों की पहचान सत्यापित नहीं हुई।');
    final adminUid=FirebaseAuth.instance.currentUser?.uid;
    if(adminUid==null) throw Exception('एडमिन सत्र सत्यापित नहीं है।');
    final marriage=d['serviceType']=='marriage';
    final batch=_db.batch();
    batch.set(_db.collection('confirmedMatches').doc(id),{
      'serviceType':d['serviceType'],'partyUids':[auid,buid],
      'partyA':{'uid':auid,'name':a['name']??a['customerName']??'','phone':a['phone']??a['customerPhone']??'','email':a['email']??a['customerEmail']??'','profile':marriage?_marriageInfo(a):_bookingInfo(a)},
      'partyB':{'uid':buid,'name':b['name']??b['customerName']??'','phone':b['phone']??'','email':b['email']??'','profile':marriage?_marriageInfo(b):_workerInfo(b)},
      'consentRecordedByAdmin':true,'consentRecordedByAdminUid':adminUid,
      'consentedPartyUids':[auid,buid],'consentMethod':'admin_verified_separate_calls',
      'consentRecordedAt':FieldValue.serverTimestamp(),'acceptedByAdminUid':adminUid,
      'acceptedAt':FieldValue.serverTimestamp(),'status':'confirmed','createdAt':FieldValue.serverTimestamp(),
    });
    batch.update(_db.collection('matchingDrafts').doc(id),{'status':'accepted','confirmedMatchId':id,'updatedAt':FieldValue.serverTimestamp()});
    if(!marriage) batch.update(_db.collection('specialServiceBookings').doc(d['sourceAId']),{
      'bookingStatus':'confirmed','workerUid':buid,'assignedWorkerId':d['sourceBId'],
      'assignedWorkerName':b['customerName']??'','assignedWorkerPhone':b['phone']??'',
      'updatedAt':FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }
  Map<String,dynamic> _marriageInfo(Map<String,dynamic> d)=>{'profileType':d['profileType']??'','age':d['age']??'','education':d['education']??'','profession':d['profession']??'','city':d['city']??'','about':d['about']??''};
  Map<String,dynamic> _bookingInfo(Map<String,dynamic> d)=>{'category':d['workType']??d['serviceCategory']??'','description':d['description']??'','area':d['serviceAddress']??''};
  Map<String,dynamic> _workerInfo(Map<String,dynamic> d)=>{'category':d['category']??'','skills':d['skills']??'','experienceYears':d['experienceYears']??0,'serviceArea':d['serviceArea']??'','expectedRate':d['expectedRate']??''};
}
