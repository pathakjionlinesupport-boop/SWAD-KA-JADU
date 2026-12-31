import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:geolocator/geolocator.dart';
import 'meeus_ephemeris.dart';
import '../screens/daily_update_sources_screen.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import '../services/intelligent_diary_service.dart';

const List<String> dailyContentGroupNames = [
  'सुविचार', 'कहानी', 'पहेली', 'श्लोक', 'चौपाई', 'सरकारी कागज',
  'घरेलू सुझाव', 'व्रत-त्यौहार', 'सरकारी योजना', 'नौकरी सवाल',
  'अंग्रेजी शब्द', 'गणित पहेली', 'स्वास्थ्य सुझाव', 'खेती सुझाव',
  'बचत सुझाव', 'बच्चे की पढ़ाई', 'महिला सुझाव', 'बुजुर्ग सुझाव',
  'दुकान सुझाव', 'यात्रा सुझाव', 'विषय मार्गदर्शन',
];

class DailyServiceItem {
  const DailyServiceItem({required this.id,required this.category,required this.name});
  final String id,category,name;
  String get contentGroup => dailyContentGroupFor(this);
  bool get hasDailyContent => hasExternalLiveData || DailyUpdateEngine.instance.dailyContentFor(this, DateTime.now()).isNotEmpty;
  // External-feed status is separate from the user's daily-content definition.
  bool get hasExternalLiveData => id.startsWith('मौसम-खेती-01') || id.startsWith('मौसम-खेती-03') || id.startsWith('मौसम-खेती-04') || id.startsWith('मौसम-खेती-05') || id == 'भाव-पैसा-06';
}
const List<DailyServiceItem> dailyServiceCatalogue = [
  DailyServiceItem(id:"कैलेंडर-त्यौहार-01",category:"कैलेंडर-त्यौहार",name:"आज की तिथि"),
  DailyServiceItem(id:"कैलेंडर-त्यौहार-02",category:"कैलेंडर-त्यौहार",name:"हिंदी पंचांग"),
  DailyServiceItem(id:"कैलेंडर-त्यौहार-03",category:"कैलेंडर-त्यौहार",name:"हिंदू महीना"),
  DailyServiceItem(id:"कैलेंडर-त्यौहार-04",category:"कैलेंडर-त्यौहार",name:"त्यौहार कैलेंडर"),
  DailyServiceItem(id:"कैलेंडर-त्यौहार-05",category:"कैलेंडर-त्यौहार",name:"व्रत सूची"),
  DailyServiceItem(id:"कैलेंडर-त्यौहार-06",category:"कैलेंडर-त्यौहार",name:"पर्व स्मरण"),
  DailyServiceItem(id:"कैलेंडर-त्यौहार-07",category:"कैलेंडर-त्यौहार",name:"शुभ दिवस"),
  DailyServiceItem(id:"कैलेंडर-त्यौहार-08",category:"कैलेंडर-त्यौहार",name:"अमावस्या सूचना"),
  DailyServiceItem(id:"कैलेंडर-त्यौहार-09",category:"कैलेंडर-त्यौहार",name:"पूर्णिमा सूचना"),
  DailyServiceItem(id:"कैलेंडर-त्यौहार-10",category:"कैलेंडर-त्यौहार",name:"मासिक संक्रांति"),
  DailyServiceItem(id:"मौसम-खेती-01",category:"मौसम-खेती",name:"आज का मौसम"),
  DailyServiceItem(id:"मौसम-खेती-02",category:"मौसम-खेती",name:"वर्षा संभावना"),
  DailyServiceItem(id:"मौसम-खेती-03",category:"मौसम-खेती",name:"तापमान सूचना"),
  DailyServiceItem(id:"मौसम-खेती-04",category:"मौसम-खेती",name:"हवा की स्थिति"),
  DailyServiceItem(id:"मौसम-खेती-05",category:"मौसम-खेती",name:"आर्द्रता सूचना"),
  DailyServiceItem(id:"मौसम-खेती-06",category:"मौसम-खेती",name:"कृषि मौसम सलाह"),
  DailyServiceItem(id:"मौसम-खेती-07",category:"मौसम-खेती",name:"बुवाई मौसम संकेत"),
  DailyServiceItem(id:"मौसम-खेती-08",category:"मौसम-खेती",name:"सिंचाई मौसम संकेत"),
  DailyServiceItem(id:"मौसम-खेती-09",category:"मौसम-खेती",name:"ओलावृष्टि चेतावनी"),
  DailyServiceItem(id:"मौसम-खेती-10",category:"मौसम-खेती",name:"मौसम बदलाव"),
  DailyServiceItem(id:"भाव-पैसा-01",category:"भाव-पैसा",name:"मंडी भाव"),
  DailyServiceItem(id:"भाव-पैसा-02",category:"भाव-पैसा",name:"सोना भाव"),
  DailyServiceItem(id:"भाव-पैसा-03",category:"भाव-पैसा",name:"चाँदी भाव"),
  DailyServiceItem(id:"भाव-पैसा-04",category:"भाव-पैसा",name:"पेट्रोल भाव"),
  DailyServiceItem(id:"भाव-पैसा-05",category:"भाव-पैसा",name:"डीजल भाव"),
  DailyServiceItem(id:"भाव-पैसा-06",category:"भाव-पैसा",name:"दैनिक मुद्रा दर"),
  DailyServiceItem(id:"भाव-पैसा-07",category:"भाव-पैसा",name:"खाद कीमत सूचना"),
  DailyServiceItem(id:"भाव-पैसा-08",category:"भाव-पैसा",name:"बीज कीमत सूचना"),
  DailyServiceItem(id:"भाव-पैसा-09",category:"भाव-पैसा",name:"दूध खरीद भाव"),
  DailyServiceItem(id:"भाव-पैसा-10",category:"भाव-पैसा",name:"स्थानीय बाजार भाव"),
  DailyServiceItem(id:"सरकारी स्कीम-ID-01",category:"सरकारी स्कीम-ID",name:"नई सरकारी योजना"),
  DailyServiceItem(id:"सरकारी स्कीम-ID-02",category:"सरकारी स्कीम-ID",name:"योजना पात्रता"),
  DailyServiceItem(id:"सरकारी स्कीम-ID-03",category:"सरकारी स्कीम-ID",name:"आवेदन दस्तावेज"),
  DailyServiceItem(id:"सरकारी स्कीम-ID-04",category:"सरकारी स्कीम-ID",name:"आधार सेवा जानकारी"),
  DailyServiceItem(id:"सरकारी स्कीम-ID-05",category:"सरकारी स्कीम-ID",name:"पैन कार्ड जानकारी"),
  DailyServiceItem(id:"सरकारी स्कीम-ID-06",category:"सरकारी स्कीम-ID",name:"मतदाता पहचान पत्र"),
  DailyServiceItem(id:"सरकारी स्कीम-ID-07",category:"सरकारी स्कीम-ID",name:"राशन कार्ड जानकारी"),
  DailyServiceItem(id:"सरकारी स्कीम-ID-08",category:"सरकारी स्कीम-ID",name:"आयुष्मान कार्ड जानकारी"),
  DailyServiceItem(id:"सरकारी स्कीम-ID-09",category:"सरकारी स्कीम-ID",name:"श्रमिक कार्ड जानकारी"),
  DailyServiceItem(id:"सरकारी स्कीम-ID-10",category:"सरकारी स्कीम-ID",name:"सरकारी ID अपडेट"),
  DailyServiceItem(id:"नौकरी-परीक्षा-01",category:"नौकरी-परीक्षा",name:"नई सरकारी नौकरी"),
  DailyServiceItem(id:"नौकरी-परीक्षा-02",category:"नौकरी-परीक्षा",name:"निजी नौकरी अवसर"),
  DailyServiceItem(id:"नौकरी-परीक्षा-03",category:"नौकरी-परीक्षा",name:"भर्ती अंतिम तिथि"),
  DailyServiceItem(id:"नौकरी-परीक्षा-04",category:"नौकरी-परीक्षा",name:"प्रवेश पत्र सूचना"),
  DailyServiceItem(id:"नौकरी-परीक्षा-05",category:"नौकरी-परीक्षा",name:"परीक्षा कैलेंडर"),
  DailyServiceItem(id:"नौकरी-परीक्षा-06",category:"नौकरी-परीक्षा",name:"परिणाम सूचना"),
  DailyServiceItem(id:"नौकरी-परीक्षा-07",category:"नौकरी-परीक्षा",name:"छात्रवृत्ति सूचना"),
  DailyServiceItem(id:"नौकरी-परीक्षा-08",category:"नौकरी-परीक्षा",name:"अप्रेंटिसशिप अवसर"),
  DailyServiceItem(id:"नौकरी-परीक्षा-09",category:"नौकरी-परीक्षा",name:"रोजगार मेला सूचना"),
  DailyServiceItem(id:"नौकरी-परीक्षा-10",category:"नौकरी-परीक्षा",name:"आवेदन स्थिति जानकारी"),
  DailyServiceItem(id:"यात्रा-स्थानीय-01",category:"यात्रा-स्थानीय",name:"स्थानीय यातायात"),
  DailyServiceItem(id:"यात्रा-स्थानीय-02",category:"यात्रा-स्थानीय",name:"बस सेवा सूचना"),
  DailyServiceItem(id:"यात्रा-स्थानीय-03",category:"यात्रा-स्थानीय",name:"रेल यात्रा सूचना"),
  DailyServiceItem(id:"यात्रा-स्थानीय-04",category:"यात्रा-स्थानीय",name:"तीर्थ स्थल जानकारी"),
  DailyServiceItem(id:"यात्रा-स्थानीय-05",category:"यात्रा-स्थानीय",name:"स्थानीय कार्यक्रम"),
  DailyServiceItem(id:"यात्रा-स्थानीय-06",category:"यात्रा-स्थानीय",name:"पर्यटन स्थल सुझाव"),
  DailyServiceItem(id:"यात्रा-स्थानीय-07",category:"यात्रा-स्थानीय",name:"सड़क स्थिति सूचना"),
  DailyServiceItem(id:"यात्रा-स्थानीय-08",category:"यात्रा-स्थानीय",name:"यात्रा मौसम सलाह"),
  DailyServiceItem(id:"यात्रा-स्थानीय-09",category:"यात्रा-स्थानीय",name:"स्थानीय सुविधा खोज"),
  DailyServiceItem(id:"यात्रा-स्थानीय-10",category:"यात्रा-स्थानीय",name:"यात्रा सुरक्षा सूचना"),
  DailyServiceItem(id:"खाना-सेहत-घर-01",category:"खाना-सेहत-घर",name:"शाकाहारी भोजन सुझाव"),
  DailyServiceItem(id:"खाना-सेहत-घर-02",category:"खाना-सेहत-घर",name:"दैनिक रसोई टिप"),
  DailyServiceItem(id:"खाना-सेहत-घर-03",category:"खाना-सेहत-घर",name:"मौसमी फल जानकारी"),
  DailyServiceItem(id:"खाना-सेहत-घर-04",category:"खाना-सेहत-घर",name:"पोषण जानकारी"),
  DailyServiceItem(id:"खाना-सेहत-घर-05",category:"खाना-सेहत-घर",name:"स्वच्छ पानी सुझाव"),
  DailyServiceItem(id:"खाना-सेहत-घर-06",category:"खाना-सेहत-घर",name:"घर की सफाई टिप"),
  DailyServiceItem(id:"खाना-सेहत-घर-07",category:"खाना-सेहत-घर",name:"रसोई सुरक्षा टिप"),
  DailyServiceItem(id:"खाना-सेहत-घर-08",category:"खाना-सेहत-घर",name:"खाद्य भंडारण सलाह"),
  DailyServiceItem(id:"खाना-सेहत-घर-09",category:"खाना-सेहत-घर",name:"घरेलू प्राथमिक सहायता"),
  DailyServiceItem(id:"खाना-सेहत-घर-10",category:"खाना-सेहत-घर",name:"स्वस्थ दिनचर्या"),
  DailyServiceItem(id:"कस्टमर संबंध-01",category:"कस्टमर संबंध",name:"ग्राहक स्वागत संदेश"),
  DailyServiceItem(id:"कस्टमर संबंध-02",category:"कस्टमर संबंध",name:"सेवा उपयोग सुझाव"),
  DailyServiceItem(id:"कस्टमर संबंध-03",category:"कस्टमर संबंध",name:"ग्राहक प्रतिक्रिया"),
  DailyServiceItem(id:"कस्टमर संबंध-04",category:"कस्टमर संबंध",name:"शिकायत स्थिति जानकारी"),
  DailyServiceItem(id:"कस्टमर संबंध-05",category:"कस्टमर संबंध",name:"बुकिंग स्थिति सूचना"),
  DailyServiceItem(id:"कस्टमर संबंध-06",category:"कस्टमर संबंध",name:"सेवा अनुस्मारक"),
  DailyServiceItem(id:"कस्टमर संबंध-07",category:"कस्टमर संबंध",name:"ग्राहक सहायता मार्गदर्शन"),
  DailyServiceItem(id:"कस्टमर संबंध-08",category:"कस्टमर संबंध",name:"ग्राहक संतुष्टि रिपोर्ट"),
  DailyServiceItem(id:"कस्टमर संबंध-09",category:"कस्टमर संबंध",name:"निष्क्रिय ग्राहक सूचना"),
  DailyServiceItem(id:"कस्टमर संबंध-10",category:"कस्टमर संबंध",name:"ग्राहक धन्यवाद संदेश"),
  DailyServiceItem(id:"मेरा काम अपने आप-01",category:"मेरा काम अपने आप",name:"दैनिक कार्य सूची"),
  DailyServiceItem(id:"मेरा काम अपने आप-02",category:"मेरा काम अपने आप",name:"लंबित काम अनुस्मारक"),
  DailyServiceItem(id:"मेरा काम अपने आप-03",category:"मेरा काम अपने आप",name:"आज की प्राथमिकता"),
  DailyServiceItem(id:"मेरा काम अपने आप-04",category:"मेरा काम अपने आप",name:"काम पूरा रिपोर्ट"),
  DailyServiceItem(id:"मेरा काम अपने आप-05",category:"मेरा काम अपने आप",name:"साप्ताहिक काम सारांश"),
  DailyServiceItem(id:"मेरा काम अपने आप-06",category:"मेरा काम अपने आप",name:"कार्य समय योजना"),
  DailyServiceItem(id:"मेरा काम अपने आप-07",category:"मेरा काम अपने आप",name:"नियमित कार्य दोहराव"),
  DailyServiceItem(id:"मेरा काम अपने आप-08",category:"मेरा काम अपने आप",name:"काम प्रगति रिपोर्ट"),
  DailyServiceItem(id:"मेरा काम अपने आप-09",category:"मेरा काम अपने आप",name:"कार्य देरी चेतावनी"),
  DailyServiceItem(id:"मेरा काम अपने आप-10",category:"मेरा काम अपने आप",name:"अगला कदम सुझाव"),
  DailyServiceItem(id:"मैचिंग-सुरक्षा-01",category:"मैचिंग-सुरक्षा",name:"विवाह मैच प्रस्ताव"),
  DailyServiceItem(id:"मैचिंग-सुरक्षा-02",category:"मैचिंग-सुरक्षा",name:"कारीगर मैच प्रस्ताव"),
  DailyServiceItem(id:"मैचिंग-सुरक्षा-03",category:"मैचिंग-सुरक्षा",name:"गाड़ी मैच प्रस्ताव"),
  DailyServiceItem(id:"मैचिंग-सुरक्षा-04",category:"मैचिंग-सुरक्षा",name:"कमरा मैच प्रस्ताव"),
  DailyServiceItem(id:"मैचिंग-सुरक्षा-05",category:"मैचिंग-सुरक्षा",name:"कैटरिंग मैच प्रस्ताव"),
  DailyServiceItem(id:"मैचिंग-सुरक्षा-06",category:"मैचिंग-सुरक्षा",name:"सेवा प्रदाता उपलब्धता"),
  DailyServiceItem(id:"मैचिंग-सुरक्षा-07",category:"मैचिंग-सुरक्षा",name:"प्रोफाइल गुणवत्ता जाँच"),
  DailyServiceItem(id:"मैचिंग-सुरक्षा-08",category:"मैचिंग-सुरक्षा",name:"सहमति स्थिति जाँच"),
  DailyServiceItem(id:"मैचिंग-सुरक्षा-09",category:"मैचिंग-सुरक्षा",name:"सुरक्षित संपर्क जाँच"),
  DailyServiceItem(id:"मैचिंग-सुरक्षा-10",category:"मैचिंग-सुरक्षा",name:"मैचिंग जोखिम समीक्षा"),
  DailyServiceItem(id:"बच्चे-पढ़ाई-01",category:"बच्चे-पढ़ाई",name:"बच्चों की पढ़ाई टिप"),
  DailyServiceItem(id:"बच्चे-पढ़ाई-02",category:"बच्चे-पढ़ाई",name:"होमवर्क योजना"),
  DailyServiceItem(id:"बच्चे-पढ़ाई-03",category:"बच्चे-पढ़ाई",name:"स्कूल कैलेंडर"),
  DailyServiceItem(id:"बच्चे-पढ़ाई-04",category:"बच्चे-पढ़ाई",name:"परीक्षा तैयारी"),
  DailyServiceItem(id:"बच्चे-पढ़ाई-05",category:"बच्चे-पढ़ाई",name:"पढ़ने की आदत"),
  DailyServiceItem(id:"बच्चे-पढ़ाई-06",category:"बच्चे-पढ़ाई",name:"गणित अभ्यास"),
  DailyServiceItem(id:"बच्चे-पढ़ाई-07",category:"बच्चे-पढ़ाई",name:"भाषा अभ्यास"),
  DailyServiceItem(id:"बच्चे-पढ़ाई-08",category:"बच्चे-पढ़ाई",name:"बाल सुरक्षा सुझाव"),
  DailyServiceItem(id:"बच्चे-पढ़ाई-09",category:"बच्चे-पढ़ाई",name:"छात्रवृत्ति जानकारी"),
  DailyServiceItem(id:"बच्चे-पढ़ाई-10",category:"बच्चे-पढ़ाई",name:"अभिभावक मार्गदर्शन"),
  DailyServiceItem(id:"महिला-परिवार-01",category:"महिला-परिवार",name:"महिला सहायता योजना"),
  DailyServiceItem(id:"महिला-परिवार-02",category:"महिला-परिवार",name:"परिवार बजट सुझाव"),
  DailyServiceItem(id:"महिला-परिवार-03",category:"महिला-परिवार",name:"मातृत्व योजना जानकारी"),
  DailyServiceItem(id:"महिला-परिवार-04",category:"महिला-परिवार",name:"महिला सुरक्षा जानकारी"),
  DailyServiceItem(id:"महिला-परिवार-05",category:"महिला-परिवार",name:"स्वरोजगार मार्गदर्शन"),
  DailyServiceItem(id:"महिला-परिवार-06",category:"महिला-परिवार",name:"परिवार स्वास्थ्य टिप"),
  DailyServiceItem(id:"महिला-परिवार-07",category:"महिला-परिवार",name:"बेटी शिक्षा योजना"),
  DailyServiceItem(id:"महिला-परिवार-08",category:"महिला-परिवार",name:"महिला कौशल प्रशिक्षण"),
  DailyServiceItem(id:"महिला-परिवार-09",category:"महिला-परिवार",name:"परिवार दस्तावेज सूची"),
  DailyServiceItem(id:"महिला-परिवार-10",category:"महिला-परिवार",name:"घरेलू सहायता जानकारी"),
  DailyServiceItem(id:"बुजुर्ग-सेहत-01",category:"बुजुर्ग-सेहत",name:"वरिष्ठ नागरिक योजना"),
  DailyServiceItem(id:"बुजुर्ग-सेहत-02",category:"बुजुर्ग-सेहत",name:"दवा समय अनुस्मारक"),
  DailyServiceItem(id:"बुजुर्ग-सेहत-03",category:"बुजुर्ग-सेहत",name:"स्वास्थ्य जाँच सूची"),
  DailyServiceItem(id:"बुजुर्ग-सेहत-04",category:"बुजुर्ग-सेहत",name:"पेंशन जानकारी"),
  DailyServiceItem(id:"बुजुर्ग-सेहत-05",category:"बुजुर्ग-सेहत",name:"वरिष्ठ सुरक्षा सुझाव"),
  DailyServiceItem(id:"बुजुर्ग-सेहत-06",category:"बुजुर्ग-सेहत",name:"चलने व्यायाम सुझाव"),
  DailyServiceItem(id:"बुजुर्ग-सेहत-07",category:"बुजुर्ग-सेहत",name:"आपात संपर्क सूची"),
  DailyServiceItem(id:"बुजुर्ग-सेहत-08",category:"बुजुर्ग-सेहत",name:"स्वास्थ्य दस्तावेज सूची"),
  DailyServiceItem(id:"बुजुर्ग-सेहत-09",category:"बुजुर्ग-सेहत",name:"सहायता सेवा जानकारी"),
  DailyServiceItem(id:"बुजुर्ग-सेहत-10",category:"बुजुर्ग-सेहत",name:"परिवार देखभाल टिप"),
  DailyServiceItem(id:"दुकान-व्यापार-01",category:"दुकान-व्यापार",name:"दुकान दैनिक हिसाब"),
  DailyServiceItem(id:"दुकान-व्यापार-02",category:"दुकान-व्यापार",name:"ग्राहक उधार अनुस्मारक"),
  DailyServiceItem(id:"दुकान-व्यापार-03",category:"दुकान-व्यापार",name:"स्टॉक सूची"),
  DailyServiceItem(id:"दुकान-व्यापार-04",category:"दुकान-व्यापार",name:"बिक्री सारांश"),
  DailyServiceItem(id:"दुकान-व्यापार-05",category:"दुकान-व्यापार",name:"दुकान सफाई सूची"),
  DailyServiceItem(id:"दुकान-व्यापार-06",category:"दुकान-व्यापार",name:"व्यापार लाइसेंस जानकारी"),
  DailyServiceItem(id:"दुकान-व्यापार-07",category:"दुकान-व्यापार",name:"GST जानकारी"),
  DailyServiceItem(id:"दुकान-व्यापार-08",category:"दुकान-व्यापार",name:"डिजिटल भुगतान सुरक्षा"),
  DailyServiceItem(id:"दुकान-व्यापार-09",category:"दुकान-व्यापार",name:"स्थानीय ग्राहक प्रचार"),
  DailyServiceItem(id:"दुकान-व्यापार-10",category:"दुकान-व्यापार",name:"व्यापार खर्च रिपोर्ट"),
  DailyServiceItem(id:"गाँव-शहर-01",category:"गाँव-शहर",name:"ग्राम पंचायत सूचना"),
  DailyServiceItem(id:"गाँव-शहर-02",category:"गाँव-शहर",name:"नगरपालिका सूचना"),
  DailyServiceItem(id:"गाँव-शहर-03",category:"गाँव-शहर",name:"स्थानीय जल आपूर्ति"),
  DailyServiceItem(id:"गाँव-शहर-04",category:"गाँव-शहर",name:"बिजली कटौती सूचना"),
  DailyServiceItem(id:"गाँव-शहर-05",category:"गाँव-शहर",name:"कचरा संग्रह सूचना"),
  DailyServiceItem(id:"गाँव-शहर-06",category:"गाँव-शहर",name:"स्थानीय स्वास्थ्य शिविर"),
  DailyServiceItem(id:"गाँव-शहर-07",category:"गाँव-शहर",name:"सामुदायिक कार्यक्रम"),
  DailyServiceItem(id:"गाँव-शहर-08",category:"गाँव-शहर",name:"स्थानीय सड़क कार्य"),
  DailyServiceItem(id:"गाँव-शहर-09",category:"गाँव-शहर",name:"जन सुविधा जानकारी"),
  DailyServiceItem(id:"गाँव-शहर-10",category:"गाँव-शहर",name:"आपदा स्थानीय सूचना"),
  DailyServiceItem(id:"धर्म-संस्कृति-01",category:"धर्म-संस्कृति",name:"दैनिक सुविचार"),
  DailyServiceItem(id:"धर्म-संस्कृति-02",category:"धर्म-संस्कृति",name:"दैनिक श्लोक"),
  DailyServiceItem(id:"धर्म-संस्कृति-03",category:"धर्म-संस्कृति",name:"रामचरितमानस चौपाई"),
  DailyServiceItem(id:"धर्म-संस्कृति-04",category:"धर्म-संस्कृति",name:"धार्मिक कथा"),
  DailyServiceItem(id:"धर्म-संस्कृति-05",category:"धर्म-संस्कृति",name:"संस्कृति प्रश्नोत्तरी"),
  DailyServiceItem(id:"धर्म-संस्कृति-06",category:"धर्म-संस्कृति",name:"आरती जानकारी"),
  DailyServiceItem(id:"धर्म-संस्कृति-07",category:"धर्म-संस्कृति",name:"पूजा विधि जानकारी"),
  DailyServiceItem(id:"धर्म-संस्कृति-08",category:"धर्म-संस्कृति",name:"धार्मिक पर्व परिचय"),
  DailyServiceItem(id:"धर्म-संस्कृति-09",category:"धर्म-संस्कृति",name:"भक्ति पहेली"),
  DailyServiceItem(id:"धर्म-संस्कृति-10",category:"धर्म-संस्कृति",name:"संस्कृत शब्द"),
  DailyServiceItem(id:"खेल-मनोरंजन-01",category:"खेल-मनोरंजन",name:"खेल समाचार सार"),
  DailyServiceItem(id:"खेल-मनोरंजन-02",category:"खेल-मनोरंजन",name:"स्थानीय खेल आयोजन"),
  DailyServiceItem(id:"खेल-मनोरंजन-03",category:"खेल-मनोरंजन",name:"खेल अभ्यास टिप"),
  DailyServiceItem(id:"खेल-मनोरंजन-04",category:"खेल-मनोरंजन",name:"बच्चों का खेल"),
  DailyServiceItem(id:"खेल-मनोरंजन-05",category:"खेल-मनोरंजन",name:"मनोरंजन सुझाव"),
  DailyServiceItem(id:"खेल-मनोरंजन-06",category:"खेल-मनोरंजन",name:"सिनेमा रिलीज सूचना"),
  DailyServiceItem(id:"खेल-मनोरंजन-07",category:"खेल-मनोरंजन",name:"टीवी कार्यक्रम जानकारी"),
  DailyServiceItem(id:"खेल-मनोरंजन-08",category:"खेल-मनोरंजन",name:"संगीत ज्ञान"),
  DailyServiceItem(id:"खेल-मनोरंजन-09",category:"खेल-मनोरंजन",name:"सामान्य ज्ञान प्रश्न"),
  DailyServiceItem(id:"खेल-मनोरंजन-10",category:"खेल-मनोरंजन",name:"दैनिक पहेली"),
  DailyServiceItem(id:"मोबाइल-तकनीक-01",category:"मोबाइल-तकनीक",name:"मोबाइल उपयोग टिप"),
  DailyServiceItem(id:"मोबाइल-तकनीक-02",category:"मोबाइल-तकनीक",name:"फोन सुरक्षा टिप"),
  DailyServiceItem(id:"मोबाइल-तकनीक-03",category:"मोबाइल-तकनीक",name:"डेटा बचत सुझाव"),
  DailyServiceItem(id:"मोबाइल-तकनीक-04",category:"मोबाइल-तकनीक",name:"ऐप उपयोग मार्गदर्शन"),
  DailyServiceItem(id:"मोबाइल-तकनीक-05",category:"मोबाइल-तकनीक",name:"ऑनलाइन धोखाधड़ी पहचान"),
  DailyServiceItem(id:"मोबाइल-तकनीक-06",category:"मोबाइल-तकनीक",name:"डिजिटल दस्तावेज टिप"),
  DailyServiceItem(id:"मोबाइल-तकनीक-07",category:"मोबाइल-तकनीक",name:"साइबर सुरक्षा सूचना"),
  DailyServiceItem(id:"मोबाइल-तकनीक-08",category:"मोबाइल-तकनीक",name:"फोन बैकअप सुझाव"),
  DailyServiceItem(id:"मोबाइल-तकनीक-09",category:"मोबाइल-तकनीक",name:"तकनीकी समस्या समाधान"),
  DailyServiceItem(id:"मोबाइल-तकनीक-10",category:"मोबाइल-तकनीक",name:"डिजिटल साक्षरता"),
  DailyServiceItem(id:"सुरक्षा-आपातकाल-01",category:"सुरक्षा-आपातकाल",name:"आपातकालीन नंबर"),
  DailyServiceItem(id:"सुरक्षा-आपातकाल-02",category:"सुरक्षा-आपातकाल",name:"आग सुरक्षा सुझाव"),
  DailyServiceItem(id:"सुरक्षा-आपातकाल-03",category:"सुरक्षा-आपातकाल",name:"बाढ़ सुरक्षा सूचना"),
  DailyServiceItem(id:"सुरक्षा-आपातकाल-04",category:"सुरक्षा-आपातकाल",name:"सड़क सुरक्षा टिप"),
  DailyServiceItem(id:"सुरक्षा-आपातकाल-05",category:"सुरक्षा-आपातकाल",name:"महिला हेल्पलाइन जानकारी"),
  DailyServiceItem(id:"सुरक्षा-आपातकाल-06",category:"सुरक्षा-आपातकाल",name:"साइबर शिकायत जानकारी"),
  DailyServiceItem(id:"सुरक्षा-आपातकाल-07",category:"सुरक्षा-आपातकाल",name:"प्राथमिक उपचार मार्गदर्शन"),
  DailyServiceItem(id:"सुरक्षा-आपातकाल-08",category:"सुरक्षा-आपातकाल",name:"आपदा तैयारी सूची"),
  DailyServiceItem(id:"सुरक्षा-आपातकाल-09",category:"सुरक्षा-आपातकाल",name:"बच्चों की सुरक्षा टिप"),
  DailyServiceItem(id:"सुरक्षा-आपातकाल-10",category:"सुरक्षा-आपातकाल",name:"धोखाधड़ी चेतावनी"),
  DailyServiceItem(id:"घर खर्च-बचत-01",category:"घर खर्च-बचत",name:"दैनिक खर्च लेखा"),
  DailyServiceItem(id:"घर खर्च-बचत-02",category:"घर खर्च-बचत",name:"मासिक बजट"),
  DailyServiceItem(id:"घर खर्च-बचत-03",category:"घर खर्च-बचत",name:"बिजली बचत टिप"),
  DailyServiceItem(id:"घर खर्च-बचत-04",category:"घर खर्च-बचत",name:"पानी बचत टिप"),
  DailyServiceItem(id:"घर खर्च-बचत-05",category:"घर खर्च-बचत",name:"रसोई बजट सुझाव"),
  DailyServiceItem(id:"घर खर्च-बचत-06",category:"घर खर्च-बचत",name:"बचत लक्ष्य"),
  DailyServiceItem(id:"घर खर्च-बचत-07",category:"घर खर्च-बचत",name:"खरीदारी सूची"),
  DailyServiceItem(id:"घर खर्च-बचत-08",category:"घर खर्च-बचत",name:"अनावश्यक खर्च चेतावनी"),
  DailyServiceItem(id:"घर खर्च-बचत-09",category:"घर खर्च-बचत",name:"ईंधन बचत सुझाव"),
  DailyServiceItem(id:"घर खर्च-बचत-10",category:"घर खर्च-बचत",name:"घरेलू बिल अनुस्मारक"),
  DailyServiceItem(id:"रोजमर्रा-घर-01",category:"रोजमर्रा-घर",name:"घर की दैनिक सफाई"),
  DailyServiceItem(id:"रोजमर्रा-घर-02",category:"रोजमर्रा-घर",name:"रसोई व्यवस्था"),
  DailyServiceItem(id:"रोजमर्रा-घर-03",category:"रोजमर्रा-घर",name:"कपड़े धोने की योजना"),
  DailyServiceItem(id:"रोजमर्रा-घर-04",category:"रोजमर्रा-घर",name:"कपड़े प्रेस अनुस्मारक"),
  DailyServiceItem(id:"रोजमर्रा-घर-05",category:"रोजमर्रा-घर",name:"पानी टंकी जाँच"),
  DailyServiceItem(id:"रोजमर्रा-घर-06",category:"रोजमर्रा-घर",name:"बिजली उपकरण जाँच"),
  DailyServiceItem(id:"रोजमर्रा-घर-07",category:"रोजमर्रा-घर",name:"गैस सिलेंडर अनुस्मारक"),
  DailyServiceItem(id:"रोजमर्रा-घर-08",category:"रोजमर्रा-घर",name:"घर की मरम्मत सूची"),
  DailyServiceItem(id:"रोजमर्रा-घर-09",category:"रोजमर्रा-घर",name:"बगीचा देखभाल"),
  DailyServiceItem(id:"रोजमर्रा-घर-10",category:"रोजमर्रा-घर",name:"किराना सूची"),
  DailyServiceItem(id:"रोजमर्रा-घर-11",category:"रोजमर्रा-घर",name:"दूध आपूर्ति अनुस्मारक"),
  DailyServiceItem(id:"रोजमर्रा-घर-12",category:"रोजमर्रा-घर",name:"कचरा निस्तारण"),
  DailyServiceItem(id:"रोजमर्रा-घर-13",category:"रोजमर्रा-घर",name:"घर का मासिक रखरखाव"),
  DailyServiceItem(id:"रोजमर्रा-घर-14",category:"रोजमर्रा-घर",name:"पंखा सफाई"),
  DailyServiceItem(id:"रोजमर्रा-घर-15",category:"रोजमर्रा-घर",name:"फ्रिज सफाई"),
  DailyServiceItem(id:"रोजमर्रा-घर-16",category:"रोजमर्रा-घर",name:"बाथरूम सफाई"),
  DailyServiceItem(id:"रोजमर्रा-घर-17",category:"रोजमर्रा-घर",name:"बिस्तर धुलाई"),
  DailyServiceItem(id:"रोजमर्रा-घर-18",category:"रोजमर्रा-घर",name:"घर की सुरक्षा जाँच"),
  DailyServiceItem(id:"रोजमर्रा-घर-19",category:"रोजमर्रा-घर",name:"दरवाजे ताले जाँच"),
  DailyServiceItem(id:"रोजमर्रा-घर-20",category:"रोजमर्रा-घर",name:"पौधों में पानी"),
  DailyServiceItem(id:"रोजमर्रा-घर-21",category:"रोजमर्रा-घर",name:"घरेलू सामान सूची"),
  DailyServiceItem(id:"रोजमर्रा-घर-22",category:"रोजमर्रा-घर",name:"रसोई गैस सुरक्षा"),
  DailyServiceItem(id:"रोजमर्रा-घर-23",category:"रोजमर्रा-घर",name:"मच्छर नियंत्रण"),
  DailyServiceItem(id:"रोजमर्रा-घर-24",category:"रोजमर्रा-घर",name:"घर बदलने की तैयारी"),
  DailyServiceItem(id:"रोजमर्रा-घर-25",category:"रोजमर्रा-घर",name:"अतिथि तैयारी"),
  DailyServiceItem(id:"रोजमर्रा-घर-26",category:"रोजमर्रा-घर",name:"त्योहार घर तैयारी"),
  DailyServiceItem(id:"रोजमर्रा-घर-27",category:"रोजमर्रा-घर",name:"घरेलू सेवा बुकिंग"),
  DailyServiceItem(id:"रोजमर्रा-घर-28",category:"रोजमर्रा-घर",name:"पानी फिल्टर रखरखाव"),
  DailyServiceItem(id:"रोजमर्रा-घर-29",category:"रोजमर्रा-घर",name:"छत जल निकासी"),
  DailyServiceItem(id:"रोजमर्रा-घर-30",category:"रोजमर्रा-घर",name:"घर खर्च सारांश"),
  DailyServiceItem(id:"काम-धंधा-01",category:"काम-धंधा",name:"कारीगर काम अवसर"),
  DailyServiceItem(id:"काम-धंधा-02",category:"काम-धंधा",name:"इलेक्ट्रिशियन काम"),
  DailyServiceItem(id:"काम-धंधा-03",category:"काम-धंधा",name:"प्लंबर काम"),
  DailyServiceItem(id:"काम-धंधा-04",category:"काम-धंधा",name:"बढ़ई काम"),
  DailyServiceItem(id:"काम-धंधा-05",category:"काम-धंधा",name:"पेंटर काम"),
  DailyServiceItem(id:"काम-धंधा-06",category:"काम-धंधा",name:"मिस्त्री काम"),
  DailyServiceItem(id:"काम-धंधा-07",category:"काम-धंधा",name:"सफाई काम"),
  DailyServiceItem(id:"काम-धंधा-08",category:"काम-धंधा",name:"कुक काम"),
  DailyServiceItem(id:"काम-धंधा-09",category:"काम-धंधा",name:"ड्राइवर काम"),
  DailyServiceItem(id:"काम-धंधा-10",category:"काम-धंधा",name:"दर्जी काम"),
  DailyServiceItem(id:"काम-धंधा-11",category:"काम-धंधा",name:"माली काम"),
  DailyServiceItem(id:"काम-धंधा-12",category:"काम-धंधा",name:"दुकान सहायक काम"),
  DailyServiceItem(id:"काम-धंधा-13",category:"काम-धंधा",name:"डिलीवरी काम"),
  DailyServiceItem(id:"काम-धंधा-14",category:"काम-धंधा",name:"ऑफिस सहायक काम"),
  DailyServiceItem(id:"काम-धंधा-15",category:"काम-धंधा",name:"कंप्यूटर ऑपरेटर काम"),
  DailyServiceItem(id:"काम-धंधा-16",category:"काम-धंधा",name:"डेटा एंट्री काम"),
  DailyServiceItem(id:"काम-धंधा-17",category:"काम-धंधा",name:"सुरक्षा गार्ड काम"),
  DailyServiceItem(id:"काम-धंधा-18",category:"काम-धंधा",name:"AC रिपेयर काम"),
  DailyServiceItem(id:"काम-धंधा-19",category:"काम-धंधा",name:"मोबाइल रिपेयर काम"),
  DailyServiceItem(id:"काम-धंधा-20",category:"काम-धंधा",name:"बाइक मैकेनिक काम"),
  DailyServiceItem(id:"काम-धंधा-21",category:"काम-धंधा",name:"कार मैकेनिक काम"),
  DailyServiceItem(id:"काम-धंधा-22",category:"काम-धंधा",name:"वेल्डिंग काम"),
  DailyServiceItem(id:"काम-धंधा-23",category:"काम-धंधा",name:"टाइल्स काम"),
  DailyServiceItem(id:"काम-धंधा-24",category:"काम-धंधा",name:"फर्नीचर काम"),
  DailyServiceItem(id:"काम-धंधा-25",category:"काम-धंधा",name:"ब्यूटी सेवा काम"),
  DailyServiceItem(id:"काम-धंधा-26",category:"काम-धंधा",name:"ट्यूशन काम"),
  DailyServiceItem(id:"काम-धंधा-27",category:"काम-धंधा",name:"घरेलू काम"),
  DailyServiceItem(id:"काम-धंधा-28",category:"काम-धंधा",name:"पैकिंग काम"),
  DailyServiceItem(id:"काम-धंधा-29",category:"काम-धंधा",name:"स्थानीय रोजगार मेला"),
  DailyServiceItem(id:"काम-धंधा-30",category:"काम-धंधा",name:"स्वरोजगार योजना"),
  DailyServiceItem(id:"शादी-परिवार-01",category:"शादी-परिवार",name:"विवाह परिचय मार्गदर्शन"),
  DailyServiceItem(id:"शादी-परिवार-02",category:"शादी-परिवार",name:"वर प्रोफाइल जाँच"),
  DailyServiceItem(id:"शादी-परिवार-03",category:"शादी-परिवार",name:"वधू प्रोफाइल जाँच"),
  DailyServiceItem(id:"शादी-परिवार-04",category:"शादी-परिवार",name:"विवाह सहमति जाँच"),
  DailyServiceItem(id:"शादी-परिवार-05",category:"शादी-परिवार",name:"परिवार परिचय"),
  DailyServiceItem(id:"शादी-परिवार-06",category:"शादी-परिवार",name:"विवाह तिथि तैयारी"),
  DailyServiceItem(id:"शादी-परिवार-07",category:"शादी-परिवार",name:"सगाई आयोजन सूची"),
  DailyServiceItem(id:"शादी-परिवार-08",category:"शादी-परिवार",name:"तिलक आयोजन सूची"),
  DailyServiceItem(id:"शादी-परिवार-09",category:"शादी-परिवार",name:"मेहंदी आयोजन सूची"),
  DailyServiceItem(id:"शादी-परिवार-10",category:"शादी-परिवार",name:"हल्दी आयोजन सूची"),
  DailyServiceItem(id:"शादी-परिवार-11",category:"शादी-परिवार",name:"विवाह निमंत्रण सूची"),
  DailyServiceItem(id:"शादी-परिवार-12",category:"शादी-परिवार",name:"विवाह बजट योजना"),
  DailyServiceItem(id:"शादी-परिवार-13",category:"शादी-परिवार",name:"विवाह स्थल तैयारी"),
  DailyServiceItem(id:"शादी-परिवार-14",category:"शादी-परिवार",name:"पंडित सेवा अनुरोध"),
  DailyServiceItem(id:"शादी-परिवार-15",category:"शादी-परिवार",name:"विवाह भोजन योजना"),
  DailyServiceItem(id:"शादी-परिवार-16",category:"शादी-परिवार",name:"कैटरिंग तुलना"),
  DailyServiceItem(id:"शादी-परिवार-17",category:"शादी-परिवार",name:"वाहन व्यवस्था"),
  DailyServiceItem(id:"शादी-परिवार-18",category:"शादी-परिवार",name:"अतिथि ठहराव"),
  DailyServiceItem(id:"शादी-परिवार-19",category:"शादी-परिवार",name:"फोटोग्राफी व्यवस्था"),
  DailyServiceItem(id:"शादी-परिवार-20",category:"शादी-परिवार",name:"संगीत कार्यक्रम"),
  DailyServiceItem(id:"शादी-परिवार-21",category:"शादी-परिवार",name:"विवाह सामग्री सूची"),
  DailyServiceItem(id:"शादी-परिवार-22",category:"शादी-परिवार",name:"कन्या पक्ष तैयारी"),
  DailyServiceItem(id:"शादी-परिवार-23",category:"शादी-परिवार",name:"वर पक्ष तैयारी"),
  DailyServiceItem(id:"शादी-परिवार-24",category:"शादी-परिवार",name:"विवाह दस्तावेज सूची"),
  DailyServiceItem(id:"शादी-परिवार-25",category:"शादी-परिवार",name:"विवाह सुरक्षा सुझाव"),
  DailyServiceItem(id:"शादी-परिवार-26",category:"शादी-परिवार",name:"विवाह मैच प्रस्ताव"),
  DailyServiceItem(id:"शादी-परिवार-27",category:"शादी-परिवार",name:"परिवार संपर्क सहमति"),
  DailyServiceItem(id:"शादी-परिवार-28",category:"शादी-परिवार",name:"विवाह बाद दस्तावेज"),
  DailyServiceItem(id:"शादी-परिवार-29",category:"शादी-परिवार",name:"गृह प्रवेश तैयारी"),
  DailyServiceItem(id:"शादी-परिवार-30",category:"शादी-परिवार",name:"परिवार कार्यक्रम"),
  DailyServiceItem(id:"खेती-बाड़ी-01",category:"खेती-बाड़ी",name:"फसल मौसम सलाह"),
  DailyServiceItem(id:"खेती-बाड़ी-02",category:"खेती-बाड़ी",name:"खेत तैयारी"),
  DailyServiceItem(id:"खेती-बाड़ी-03",category:"खेती-बाड़ी",name:"मिट्टी जाँच जानकारी"),
  DailyServiceItem(id:"खेती-बाड़ी-04",category:"खेती-बाड़ी",name:"बीज चयन जानकारी"),
  DailyServiceItem(id:"खेती-बाड़ी-05",category:"खेती-बाड़ी",name:"बीज उपचार जानकारी"),
  DailyServiceItem(id:"खेती-बाड़ी-06",category:"खेती-बाड़ी",name:"बुवाई समय सूचना"),
  DailyServiceItem(id:"खेती-बाड़ी-07",category:"खेती-बाड़ी",name:"सिंचाई योजना"),
  DailyServiceItem(id:"खेती-बाड़ी-08",category:"खेती-बाड़ी",name:"खरपतवार नियंत्रण जानकारी"),
  DailyServiceItem(id:"खेती-बाड़ी-09",category:"खेती-बाड़ी",name:"जैविक खाद जानकारी"),
  DailyServiceItem(id:"खेती-बाड़ी-10",category:"खेती-बाड़ी",name:"खाद उपयोग सलाह"),
  DailyServiceItem(id:"खेती-बाड़ी-11",category:"खेती-बाड़ी",name:"कीट पहचान जानकारी"),
  DailyServiceItem(id:"खेती-बाड़ी-12",category:"खेती-बाड़ी",name:"रोग पहचान जानकारी"),
  DailyServiceItem(id:"खेती-बाड़ी-13",category:"खेती-बाड़ी",name:"फसल सुरक्षा सलाह"),
  DailyServiceItem(id:"खेती-बाड़ी-14",category:"खेती-बाड़ी",name:"फसल कटाई समय"),
  DailyServiceItem(id:"खेती-बाड़ी-15",category:"खेती-बाड़ी",name:"फसल भंडारण सलाह"),
  DailyServiceItem(id:"खेती-बाड़ी-16",category:"खेती-बाड़ी",name:"मंडी बिक्री तैयारी"),
  DailyServiceItem(id:"खेती-बाड़ी-17",category:"खेती-बाड़ी",name:"कृषि यंत्र जानकारी"),
  DailyServiceItem(id:"खेती-बाड़ी-18",category:"खेती-बाड़ी",name:"ट्रैक्टर सेवा खोज"),
  DailyServiceItem(id:"खेती-बाड़ी-19",category:"खेती-बाड़ी",name:"कृषि बिजली जानकारी"),
  DailyServiceItem(id:"खेती-बाड़ी-20",category:"खेती-बाड़ी",name:"किसान योजना जानकारी"),
  DailyServiceItem(id:"खेती-बाड़ी-21",category:"खेती-बाड़ी",name:"फसल बीमा जानकारी"),
  DailyServiceItem(id:"खेती-बाड़ी-22",category:"खेती-बाड़ी",name:"पशुपालन सलाह"),
  DailyServiceItem(id:"खेती-बाड़ी-23",category:"खेती-बाड़ी",name:"डेयरी जानकारी"),
  DailyServiceItem(id:"खेती-बाड़ी-24",category:"खेती-बाड़ी",name:"मधुमक्खी पालन जानकारी"),
  DailyServiceItem(id:"खेती-बाड़ी-25",category:"खेती-बाड़ी",name:"मशरूम खेती जानकारी"),
  DailyServiceItem(id:"खेती-बाड़ी-26",category:"खेती-बाड़ी",name:"सब्जी खेती सलाह"),
  DailyServiceItem(id:"खेती-बाड़ी-27",category:"खेती-बाड़ी",name:"फल बागवानी सलाह"),
  DailyServiceItem(id:"खेती-बाड़ी-28",category:"खेती-बाड़ी",name:"कृषि प्रशिक्षण सूचना"),
  DailyServiceItem(id:"खेती-बाड़ी-29",category:"खेती-बाड़ी",name:"किसान हेल्पलाइन"),
  DailyServiceItem(id:"खेती-बाड़ी-30",category:"खेती-बाड़ी",name:"कृषि खर्च लेखा"),
  DailyServiceItem(id:"सेहत-01",category:"सेहत",name:"दैनिक स्वास्थ्य टिप"),
  DailyServiceItem(id:"सेहत-02",category:"सेहत",name:"पानी पीने अनुस्मारक"),
  DailyServiceItem(id:"सेहत-03",category:"सेहत",name:"चलने की आदत"),
  DailyServiceItem(id:"सेहत-04",category:"सेहत",name:"नींद दिनचर्या"),
  DailyServiceItem(id:"सेहत-05",category:"सेहत",name:"संतुलित भोजन जानकारी"),
  DailyServiceItem(id:"सेहत-06",category:"सेहत",name:"मौसमी बीमारी जानकारी"),
  DailyServiceItem(id:"सेहत-07",category:"सेहत",name:"स्वच्छता सुझाव"),
  DailyServiceItem(id:"सेहत-08",category:"सेहत",name:"दंत स्वच्छता टिप"),
  DailyServiceItem(id:"सेहत-09",category:"सेहत",name:"आँख देखभाल टिप"),
  DailyServiceItem(id:"सेहत-10",category:"सेहत",name:"मानसिक स्वास्थ्य सहायता"),
  DailyServiceItem(id:"सेहत-11",category:"सेहत",name:"योग अभ्यास जानकारी"),
  DailyServiceItem(id:"सेहत-12",category:"सेहत",name:"व्यायाम सुझाव"),
  DailyServiceItem(id:"सेहत-13",category:"सेहत",name:"टीकाकरण जानकारी"),
  DailyServiceItem(id:"सेहत-14",category:"सेहत",name:"स्वास्थ्य शिविर सूचना"),
  DailyServiceItem(id:"सेहत-15",category:"सेहत",name:"रक्तदान जानकारी"),
  DailyServiceItem(id:"सेहत-16",category:"सेहत",name:"प्राथमिक उपचार जानकारी"),
  DailyServiceItem(id:"सेहत-17",category:"सेहत",name:"डॉक्टर मुलाकात तैयारी"),
  DailyServiceItem(id:"सेहत-18",category:"सेहत",name:"स्वास्थ्य रिपोर्ट सूची"),
  DailyServiceItem(id:"सेहत-19",category:"सेहत",name:"दवा लेबल समझ"),
  DailyServiceItem(id:"सेहत-20",category:"सेहत",name:"आपात स्वास्थ्य सहायता"),
  DailyServiceItem(id:"सेहत-21",category:"सेहत",name:"बच्चों का पोषण"),
  DailyServiceItem(id:"सेहत-22",category:"सेहत",name:"महिला स्वास्थ्य जानकारी"),
  DailyServiceItem(id:"सेहत-23",category:"सेहत",name:"वरिष्ठ स्वास्थ्य जानकारी"),
  DailyServiceItem(id:"सेहत-24",category:"सेहत",name:"गर्मी से बचाव"),
  DailyServiceItem(id:"सेहत-25",category:"सेहत",name:"सर्दी से बचाव"),
  DailyServiceItem(id:"सेहत-26",category:"सेहत",name:"लू चेतावनी"),
  DailyServiceItem(id:"सेहत-27",category:"सेहत",name:"डेंगू रोकथाम"),
  DailyServiceItem(id:"सेहत-28",category:"सेहत",name:"मलेरिया रोकथाम"),
  DailyServiceItem(id:"सेहत-29",category:"सेहत",name:"स्वास्थ्य बीमा जानकारी"),
  DailyServiceItem(id:"सेहत-30",category:"सेहत",name:"स्वास्थ्य सेवा खोज"),
  DailyServiceItem(id:"पढ़ाई-करियर-01",category:"पढ़ाई-करियर",name:"करियर मार्गदर्शन"),
  DailyServiceItem(id:"पढ़ाई-करियर-02",category:"पढ़ाई-करियर",name:"कक्षा अध्ययन योजना"),
  DailyServiceItem(id:"पढ़ाई-करियर-03",category:"पढ़ाई-करियर",name:"प्रतियोगी परीक्षा तैयारी"),
  DailyServiceItem(id:"पढ़ाई-करियर-04",category:"पढ़ाई-करियर",name:"दैनिक सामान्य ज्ञान"),
  DailyServiceItem(id:"पढ़ाई-करियर-05",category:"पढ़ाई-करियर",name:"गणित अभ्यास प्रश्न"),
  DailyServiceItem(id:"पढ़ाई-करियर-06",category:"पढ़ाई-करियर",name:"अंग्रेजी अभ्यास"),
  DailyServiceItem(id:"पढ़ाई-करियर-07",category:"पढ़ाई-करियर",name:"हिंदी व्याकरण अभ्यास"),
  DailyServiceItem(id:"पढ़ाई-करियर-08",category:"पढ़ाई-करियर",name:"कंप्यूटर कौशल"),
  DailyServiceItem(id:"पढ़ाई-करियर-09",category:"पढ़ाई-करियर",name:"डिजिटल कौशल प्रशिक्षण"),
  DailyServiceItem(id:"पढ़ाई-करियर-10",category:"पढ़ाई-करियर",name:"ITI जानकारी"),
  DailyServiceItem(id:"पढ़ाई-करियर-11",category:"पढ़ाई-करियर",name:"पॉलिटेक्निक जानकारी"),
  DailyServiceItem(id:"पढ़ाई-करियर-12",category:"पढ़ाई-करियर",name:"कॉलेज प्रवेश सूचना"),
  DailyServiceItem(id:"पढ़ाई-करियर-13",category:"पढ़ाई-करियर",name:"विश्वविद्यालय परीक्षा"),
  DailyServiceItem(id:"पढ़ाई-करियर-14",category:"पढ़ाई-करियर",name:"छात्रवृत्ति आवेदन"),
  DailyServiceItem(id:"पढ़ाई-करियर-15",category:"पढ़ाई-करियर",name:"ऑनलाइन कोर्स जानकारी"),
  DailyServiceItem(id:"पढ़ाई-करियर-16",category:"पढ़ाई-करियर",name:"कौशल विकास योजना"),
  DailyServiceItem(id:"पढ़ाई-करियर-17",category:"पढ़ाई-करियर",name:"इंटरव्यू तैयारी"),
  DailyServiceItem(id:"पढ़ाई-करियर-18",category:"पढ़ाई-करियर",name:"रिज्यूमे मार्गदर्शन"),
  DailyServiceItem(id:"पढ़ाई-करियर-19",category:"पढ़ाई-करियर",name:"नौकरी आवेदन तैयारी"),
  DailyServiceItem(id:"पढ़ाई-करियर-20",category:"पढ़ाई-करियर",name:"अप्रेंटिसशिप खोज"),
  DailyServiceItem(id:"पढ़ाई-करियर-21",category:"पढ़ाई-करियर",name:"सरकारी परीक्षा कैलेंडर"),
  DailyServiceItem(id:"पढ़ाई-करियर-22",category:"पढ़ाई-करियर",name:"परीक्षा परिणाम"),
  DailyServiceItem(id:"पढ़ाई-करियर-23",category:"पढ़ाई-करियर",name:"एडमिट कार्ड सूचना"),
  DailyServiceItem(id:"पढ़ाई-करियर-24",category:"पढ़ाई-करियर",name:"पुस्तक सुझाव"),
  DailyServiceItem(id:"पढ़ाई-करियर-25",category:"पढ़ाई-करियर",name:"पढ़ाई समय सारणी"),
  DailyServiceItem(id:"पढ़ाई-करियर-26",category:"पढ़ाई-करियर",name:"करियर रुचि मार्गदर्शन"),
  DailyServiceItem(id:"पढ़ाई-करियर-27",category:"पढ़ाई-करियर",name:"विदेशी भाषा अभ्यास"),
  DailyServiceItem(id:"पढ़ाई-करियर-28",category:"पढ़ाई-करियर",name:"व्यावसायिक प्रशिक्षण"),
  DailyServiceItem(id:"पढ़ाई-करियर-29",category:"पढ़ाई-करियर",name:"महिला कौशल कोर्स"),
  DailyServiceItem(id:"पढ़ाई-करियर-30",category:"पढ़ाई-करियर",name:"युवा रोजगार सहायता"),
  DailyServiceItem(id:"सरकारी कागज-01",category:"सरकारी कागज",name:"आधार अपडेट दस्तावेज"),
  DailyServiceItem(id:"सरकारी कागज-02",category:"सरकारी कागज",name:"पैन आवेदन दस्तावेज"),
  DailyServiceItem(id:"सरकारी कागज-03",category:"सरकारी कागज",name:"वोटर कार्ड आवेदन"),
  DailyServiceItem(id:"सरकारी कागज-04",category:"सरकारी कागज",name:"राशन कार्ड आवेदन"),
  DailyServiceItem(id:"सरकारी कागज-05",category:"सरकारी कागज",name:"आय प्रमाण पत्र"),
  DailyServiceItem(id:"सरकारी कागज-06",category:"सरकारी कागज",name:"जाति प्रमाण पत्र जानकारी"),
  DailyServiceItem(id:"सरकारी कागज-07",category:"सरकारी कागज",name:"निवास प्रमाण पत्र"),
  DailyServiceItem(id:"सरकारी कागज-08",category:"सरकारी कागज",name:"जन्म प्रमाण पत्र"),
  DailyServiceItem(id:"सरकारी कागज-09",category:"सरकारी कागज",name:"मृत्यु प्रमाण पत्र"),
  DailyServiceItem(id:"सरकारी कागज-10",category:"सरकारी कागज",name:"विवाह प्रमाण पत्र"),
  DailyServiceItem(id:"सरकारी कागज-11",category:"सरकारी कागज",name:"ई-श्रम पंजीकरण"),
  DailyServiceItem(id:"सरकारी कागज-12",category:"सरकारी कागज",name:"श्रमिक कार्ड दस्तावेज"),
  DailyServiceItem(id:"सरकारी कागज-13",category:"सरकारी कागज",name:"आयुष्मान कार्ड पात्रता"),
  DailyServiceItem(id:"सरकारी कागज-14",category:"सरकारी कागज",name:"ड्राइविंग लाइसेंस"),
  DailyServiceItem(id:"सरकारी कागज-15",category:"सरकारी कागज",name:"वाहन RC जानकारी"),
  DailyServiceItem(id:"सरकारी कागज-16",category:"सरकारी कागज",name:"पासपोर्ट दस्तावेज"),
  DailyServiceItem(id:"सरकारी कागज-17",category:"सरकारी कागज",name:"बैंक KYC जानकारी"),
  DailyServiceItem(id:"सरकारी कागज-18",category:"सरकारी कागज",name:"पेंशन आवेदन दस्तावेज"),
  DailyServiceItem(id:"सरकारी कागज-19",category:"सरकारी कागज",name:"किसान पंजीकरण"),
  DailyServiceItem(id:"सरकारी कागज-20",category:"सरकारी कागज",name:"भूमि रिकॉर्ड जानकारी"),
  DailyServiceItem(id:"सरकारी कागज-21",category:"सरकारी कागज",name:"बिजली कनेक्शन दस्तावेज"),
  DailyServiceItem(id:"सरकारी कागज-22",category:"सरकारी कागज",name:"पानी कनेक्शन दस्तावेज"),
  DailyServiceItem(id:"सरकारी कागज-23",category:"सरकारी कागज",name:"दुकान लाइसेंस"),
  DailyServiceItem(id:"सरकारी कागज-24",category:"सरकारी कागज",name:"GST पंजीकरण जानकारी"),
  DailyServiceItem(id:"सरकारी कागज-25",category:"सरकारी कागज",name:"उद्यम पंजीकरण"),
  DailyServiceItem(id:"सरकारी कागज-26",category:"सरकारी कागज",name:"चरित्र प्रमाण पत्र"),
  DailyServiceItem(id:"सरकारी कागज-27",category:"सरकारी कागज",name:"दिव्यांग प्रमाण पत्र"),
  DailyServiceItem(id:"सरकारी कागज-28",category:"सरकारी कागज",name:"छात्र प्रमाण पत्र"),
  DailyServiceItem(id:"सरकारी कागज-29",category:"सरकारी कागज",name:"सरकारी आवेदन स्थिति"),
  DailyServiceItem(id:"सरकारी कागज-30",category:"सरकारी कागज",name:"दस्तावेज नवीनीकरण"),
  DailyServiceItem(id:"यात्रा-वाहन-01",category:"यात्रा-वाहन",name:"स्थानीय टैक्सी खोज"),
  DailyServiceItem(id:"यात्रा-वाहन-02",category:"यात्रा-वाहन",name:"ऑटो रिक्शा सेवा"),
  DailyServiceItem(id:"यात्रा-वाहन-03",category:"यात्रा-वाहन",name:"बस समय जानकारी"),
  DailyServiceItem(id:"यात्रा-वाहन-04",category:"यात्रा-वाहन",name:"रेल टिकट जानकारी"),
  DailyServiceItem(id:"यात्रा-वाहन-05",category:"यात्रा-वाहन",name:"हवाई यात्रा तैयारी"),
  DailyServiceItem(id:"यात्रा-वाहन-06",category:"यात्रा-वाहन",name:"तीर्थ यात्रा योजना"),
  DailyServiceItem(id:"यात्रा-वाहन-07",category:"यात्रा-वाहन",name:"हरिद्वार दर्शन योजना"),
  DailyServiceItem(id:"यात्रा-वाहन-08",category:"यात्रा-वाहन",name:"यात्रा बजट"),
  DailyServiceItem(id:"यात्रा-वाहन-09",category:"यात्रा-वाहन",name:"यात्रा पैकिंग सूची"),
  DailyServiceItem(id:"यात्रा-वाहन-10",category:"यात्रा-वाहन",name:"होटल कमरा खोज"),
  DailyServiceItem(id:"यात्रा-वाहन-11",category:"यात्रा-वाहन",name:"धर्मशाला जानकारी"),
  DailyServiceItem(id:"यात्रा-वाहन-12",category:"यात्रा-वाहन",name:"वाहन किराया अनुरोध"),
  DailyServiceItem(id:"यात्रा-वाहन-13",category:"यात्रा-वाहन",name:"ड्राइवर उपलब्धता"),
  DailyServiceItem(id:"यात्रा-वाहन-14",category:"यात्रा-वाहन",name:"कार सर्विस अनुस्मारक"),
  DailyServiceItem(id:"यात्रा-वाहन-15",category:"यात्रा-वाहन",name:"बाइक सर्विस अनुस्मारक"),
  DailyServiceItem(id:"यात्रा-वाहन-16",category:"यात्रा-वाहन",name:"टायर जाँच अनुस्मारक"),
  DailyServiceItem(id:"यात्रा-वाहन-17",category:"यात्रा-वाहन",name:"वाहन बीमा जानकारी"),
  DailyServiceItem(id:"यात्रा-वाहन-18",category:"यात्रा-वाहन",name:"PUC जानकारी"),
  DailyServiceItem(id:"यात्रा-वाहन-19",category:"यात्रा-वाहन",name:"ड्राइविंग लाइसेंस नवीनीकरण"),
  DailyServiceItem(id:"यात्रा-वाहन-20",category:"यात्रा-वाहन",name:"सड़क सुरक्षा जानकारी"),
  DailyServiceItem(id:"यात्रा-वाहन-21",category:"यात्रा-वाहन",name:"यात्रा मौसम अलर्ट"),
  DailyServiceItem(id:"यात्रा-वाहन-22",category:"यात्रा-वाहन",name:"यात्रा दस्तावेज सूची"),
  DailyServiceItem(id:"यात्रा-वाहन-23",category:"यात्रा-वाहन",name:"परिवार यात्रा योजना"),
  DailyServiceItem(id:"यात्रा-वाहन-24",category:"यात्रा-वाहन",name:"वरिष्ठ यात्रा सहायता"),
  DailyServiceItem(id:"यात्रा-वाहन-25",category:"यात्रा-वाहन",name:"दिव्यांग यात्रा सुविधा"),
  DailyServiceItem(id:"यात्रा-वाहन-26",category:"यात्रा-वाहन",name:"स्थानीय पार्किंग जानकारी"),
  DailyServiceItem(id:"यात्रा-वाहन-27",category:"यात्रा-वाहन",name:"ईंधन स्टेशन जानकारी"),
  DailyServiceItem(id:"यात्रा-वाहन-28",category:"यात्रा-वाहन",name:"आपात वाहन सहायता"),
  DailyServiceItem(id:"यात्रा-वाहन-29",category:"यात्रा-वाहन",name:"यात्रा शिकायत जानकारी"),
  DailyServiceItem(id:"यात्रा-वाहन-30",category:"यात्रा-वाहन",name:"स्थानीय पर्यटन मार्ग"),
  DailyServiceItem(id:"मनोरंजन-समाज-01",category:"मनोरंजन-समाज",name:"आज का सुविचार"),
  DailyServiceItem(id:"मनोरंजन-समाज-02",category:"मनोरंजन-समाज",name:"दैनिक कहानी"),
  DailyServiceItem(id:"मनोरंजन-समाज-03",category:"मनोरंजन-समाज",name:"बच्चों की कहानी"),
  DailyServiceItem(id:"मनोरंजन-समाज-04",category:"मनोरंजन-समाज",name:"प्रेरक प्रसंग"),
  DailyServiceItem(id:"मनोरंजन-समाज-05",category:"मनोरंजन-समाज",name:"दैनिक पहेली"),
  DailyServiceItem(id:"मनोरंजन-समाज-06",category:"मनोरंजन-समाज",name:"शब्द खेल"),
  DailyServiceItem(id:"मनोरंजन-समाज-07",category:"मनोरंजन-समाज",name:"सामान्य ज्ञान"),
  DailyServiceItem(id:"मनोरंजन-समाज-08",category:"मनोरंजन-समाज",name:"इतिहास परिचय"),
  DailyServiceItem(id:"मनोरंजन-समाज-09",category:"मनोरंजन-समाज",name:"भारतीय संस्कृति परिचय"),
  DailyServiceItem(id:"मनोरंजन-समाज-10",category:"मनोरंजन-समाज",name:"लोकगीत जानकारी"),
  DailyServiceItem(id:"मनोरंजन-समाज-11",category:"मनोरंजन-समाज",name:"लोककला परिचय"),
  DailyServiceItem(id:"मनोरंजन-समाज-12",category:"मनोरंजन-समाज",name:"त्योहार परंपरा"),
  DailyServiceItem(id:"मनोरंजन-समाज-13",category:"मनोरंजन-समाज",name:"साहित्य परिचय"),
  DailyServiceItem(id:"मनोरंजन-समाज-14",category:"मनोरंजन-समाज",name:"कविता पाठ"),
  DailyServiceItem(id:"मनोरंजन-समाज-15",category:"मनोरंजन-समाज",name:"श्लोक अर्थ"),
  DailyServiceItem(id:"मनोरंजन-समाज-16",category:"मनोरंजन-समाज",name:"चौपाई अर्थ"),
  DailyServiceItem(id:"मनोरंजन-समाज-17",category:"मनोरंजन-समाज",name:"रामायण प्रसंग"),
  DailyServiceItem(id:"मनोरंजन-समाज-18",category:"मनोरंजन-समाज",name:"महाभारत प्रसंग"),
  DailyServiceItem(id:"मनोरंजन-समाज-19",category:"मनोरंजन-समाज",name:"नैतिक शिक्षा कहानी"),
  DailyServiceItem(id:"मनोरंजन-समाज-20",category:"मनोरंजन-समाज",name:"परिवार खेल"),
  DailyServiceItem(id:"मनोरंजन-समाज-21",category:"मनोरंजन-समाज",name:"बच्चों की गतिविधि"),
  DailyServiceItem(id:"मनोरंजन-समाज-22",category:"मनोरंजन-समाज",name:"स्थानीय मेले सूचना"),
  DailyServiceItem(id:"मनोरंजन-समाज-23",category:"मनोरंजन-समाज",name:"सामाजिक कार्यक्रम"),
  DailyServiceItem(id:"मनोरंजन-समाज-24",category:"मनोरंजन-समाज",name:"स्वयंसेवा अवसर"),
  DailyServiceItem(id:"मनोरंजन-समाज-25",category:"मनोरंजन-समाज",name:"रक्तदान शिविर"),
  DailyServiceItem(id:"मनोरंजन-समाज-26",category:"मनोरंजन-समाज",name:"सफाई अभियान"),
  DailyServiceItem(id:"मनोरंजन-समाज-27",category:"मनोरंजन-समाज",name:"सामुदायिक सहायता"),
  DailyServiceItem(id:"मनोरंजन-समाज-28",category:"मनोरंजन-समाज",name:"खेल गतिविधि"),
  DailyServiceItem(id:"मनोरंजन-समाज-29",category:"मनोरंजन-समाज",name:"मनोरंजन कैलेंडर"),
  DailyServiceItem(id:"मनोरंजन-समाज-30",category:"मनोरंजन-समाज",name:"आज का प्रश्न"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-01",category:"सुरक्षा-पैसा-ऐप",name:"UPI सुरक्षा जानकारी"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-02",category:"सुरक्षा-पैसा-ऐप",name:"OTP सुरक्षा चेतावनी"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-03",category:"सुरक्षा-पैसा-ऐप",name:"PIN सुरक्षा सुझाव"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-04",category:"सुरक्षा-पैसा-ऐप",name:"फर्जी कॉल पहचान"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-05",category:"सुरक्षा-पैसा-ऐप",name:"फर्जी लिंक पहचान"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-06",category:"सुरक्षा-पैसा-ऐप",name:"बैंक धोखाधड़ी शिकायत"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-07",category:"सुरक्षा-पैसा-ऐप",name:"साइबर अपराध रिपोर्ट"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-08",category:"सुरक्षा-पैसा-ऐप",name:"मोबाइल ऐप अनुमति जाँच"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-09",category:"सुरक्षा-पैसा-ऐप",name:"डेटा गोपनीयता टिप"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-10",category:"सुरक्षा-पैसा-ऐप",name:"पासवर्ड सुरक्षा सलाह"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-11",category:"सुरक्षा-पैसा-ऐप",name:"फोन खोने पर कदम"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-12",category:"सुरक्षा-पैसा-ऐप",name:"सिम सुरक्षा जानकारी"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-13",category:"सुरक्षा-पैसा-ऐप",name:"डिजिटल भुगतान सावधानी"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-14",category:"सुरक्षा-पैसा-ऐप",name:"QR कोड सुरक्षा"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-15",category:"सुरक्षा-पैसा-ऐप",name:"ऑनलाइन खरीद सुरक्षा"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-16",category:"सुरक्षा-पैसा-ऐप",name:"सोशल मीडिया सुरक्षा"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-17",category:"सुरक्षा-पैसा-ऐप",name:"बच्चों की ऑनलाइन सुरक्षा"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-18",category:"सुरक्षा-पैसा-ऐप",name:"वृद्ध ऑनलाइन सुरक्षा"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-19",category:"सुरक्षा-पैसा-ऐप",name:"ऐप अपडेट सूचना"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-20",category:"सुरक्षा-पैसा-ऐप",name:"सुरक्षित लॉगिन सलाह"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-21",category:"सुरक्षा-पैसा-ऐप",name:"खाता रिकवरी जानकारी"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-22",category:"सुरक्षा-पैसा-ऐप",name:"बैंक हेल्पलाइन जानकारी"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-23",category:"सुरक्षा-पैसा-ऐप",name:"UPI शिकायत प्रक्रिया"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-24",category:"सुरक्षा-पैसा-ऐप",name:"अनधिकृत भुगतान कदम"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-25",category:"सुरक्षा-पैसा-ऐप",name:"फिशिंग पहचान"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-26",category:"सुरक्षा-पैसा-ऐप",name:"स्क्रीन लॉक सुझाव"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-27",category:"सुरक्षा-पैसा-ऐप",name:"बैकअप सुरक्षा"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-28",category:"सुरक्षा-पैसा-ऐप",name:"डिजिटल वॉलेट जानकारी"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-29",category:"सुरक्षा-पैसा-ऐप",name:"सुरक्षित नेटवर्क सलाह"),
  DailyServiceItem(id:"सुरक्षा-पैसा-ऐप-30",category:"सुरक्षा-पैसा-ऐप",name:"गोपनीयता सेटिंग मार्गदर्शन")
];
const Map<String,int> dailyServiceCounts = {"कैलेंडर-त्यौहार":10,"मौसम-खेती":10,"भाव-पैसा":10,"सरकारी स्कीम-ID":10,"नौकरी-परीक्षा":10,"यात्रा-स्थानीय":10,"खाना-सेहत-घर":10,"कस्टमर संबंध":10,"मेरा काम अपने आप":10,"मैचिंग-सुरक्षा":10,"बच्चे-पढ़ाई":10,"महिला-परिवार":10,"बुजुर्ग-सेहत":10,"दुकान-व्यापार":10,"गाँव-शहर":10,"धर्म-संस्कृति":10,"खेल-मनोरंजन":10,"मोबाइल-तकनीक":10,"सुरक्षा-आपातकाल":10,"घर खर्च-बचत":10,"रोजमर्रा-घर":30,"काम-धंधा":30,"शादी-परिवार":30,"खेती-बाड़ी":30,"सेहत":30,"पढ़ाई-करियर":30,"सरकारी कागज":30,"यात्रा-वाहन":30,"मनोरंजन-समाज":30,"सुरक्षा-पैसा-ऐप":30};

String dailyContentGroupFor(DailyServiceItem item) {
  final c = item.category, n = item.name, id = item.id;
  const liveOnlyIds = <String>{
    'भाव-पैसा-01', 'भाव-पैसा-02', 'भाव-पैसा-03', 'भाव-पैसा-04', 'भाव-पैसा-05',
    'सरकारी स्कीम-ID-01',
    'नौकरी-परीक्षा-01', 'नौकरी-परीक्षा-02', 'नौकरी-परीक्षा-08', 'नौकरी-परीक्षा-09',
    'यात्रा-स्थानीय-02', 'यात्रा-स्थानीय-03',
  };
  if (liveOnlyIds.contains(id) || item.hasExternalLiveData) return '';
  if (c == 'कैलेंडर-त्यौहार') {
    if (id.endsWith('-01') || id.endsWith('-02') || id.endsWith('-03')) return 'व्रत-त्यौहार';
    return 'विषय मार्गदर्शन';
  }
  if (c == 'मौसम-खेती' || c == 'भाव-पैसा' || c == 'नौकरी-परीक्षा' || c == 'यात्रा-स्थानीय') return 'विषय मार्गदर्शन';
  if (c == 'सरकारी स्कीम-ID') {
    if (id.endsWith('-01')) return 'विषय मार्गदर्शन';
    if (id.endsWith('-02') || id.endsWith('-08')) return 'सरकारी योजना';
    return 'सरकारी कागज';
  }
  if (c == 'खाना-सेहत-घर') {
    if (n.contains('शाकाहारी') || n.contains('पोषण') || n.contains('फल') || n.contains('स्वस्थ') || n.contains('प्राथमिक')) return 'स्वास्थ्य सुझाव';
    return 'घरेलू सुझाव';
  }
  if (c == 'कस्टमर संबंध' || c == 'मेरा काम अपने आप' || c == 'मैचिंग-सुरक्षा') return 'विषय मार्गदर्शन';
  if (c == 'बच्चे-पढ़ाई') {
    if (n.contains('गणित')) return 'गणित पहेली';
    if (n.contains('भाषा')) return 'अंग्रेजी शब्द';
    if (n.contains('छात्रवृत्ति')) return 'सरकारी योजना';
    if (n.contains('सुरक्षा')) return 'विषय मार्गदर्शन';
    return 'बच्चे की पढ़ाई';
  }
  if (c == 'महिला-परिवार') {
    if (n.contains('महिला सहायता योजना') || n.contains('महिला सुरक्षा जानकारी') || n.contains('महिला कौशल प्रशिक्षण')) return 'विषय मार्गदर्शन';
    if (n.contains('मातृत्व') || n.contains('बेटी शिक्षा')) return 'सरकारी योजना';
    if (n.contains('परिवार बजट')) return 'बचत सुझाव';
    if (n.contains('दस्तावेज')) return 'सरकारी कागज';
    return 'महिला सुझाव';
  }
  if (c == 'बुजुर्ग-सेहत') {
    if (n.contains('वरिष्ठ नागरिक योजना') || n.contains('पेंशन जानकारी')) return 'सरकारी योजना';
    return 'बुजुर्ग सुझाव';
  }
  if (c == 'दुकान-व्यापार') {
    if (n.contains('लाइसेंस') || n.contains('GST')) return 'सरकारी कागज';
    if (n.contains('डिजिटल भुगतान')) return 'विषय मार्गदर्शन';
    return 'दुकान सुझाव';
  }
  if (c == 'काम-धंधा' || c == 'गाँव-शहर' || c == 'शादी-परिवार') return 'विषय मार्गदर्शन';
  if (c == 'खेती-बाड़ी') {
    if (n.contains('किसान योजना')) return 'सरकारी योजना';
    if (n.contains('ट्रैक्टर सेवा') || n.contains('कृषि बिजली') || n.contains('किसान हेल्पलाइन') || n.contains('फसल बीमा') || n.contains('डेयरी जानकारी') || n.contains('मधुमक्खी') || n.contains('मशरूम') || n.contains('पशुपालन') || n.contains('कृषि प्रशिक्षण') || n.contains('कृषि यंत्र') || n.contains('फसल मौसम')) return 'विषय मार्गदर्शन';
    return 'खेती सुझाव';
  }
  if (c == 'धर्म-संस्कृति' || c == 'मनोरंजन-समाज') {
    if (n.contains('श्लोक')) return 'श्लोक';
    if (n.contains('चौपाई')) return 'चौपाई';
    if (n.contains('रामायण प्रसंग')) return 'कहानी';
    if (n.contains('पहेली') || n.contains('प्रश्न') || n.contains('शब्द खेल') || n.contains('खेल')) return 'पहेली';
    if (n.contains('सुविचार')) return 'सुविचार';
    if (n.contains('कहानी') || n.contains('कथा') || n.contains('प्रसंग')) return 'कहानी';
    if (n.contains('त्योहार') || n.contains('पर्व')) return 'व्रत-त्यौहार';
    return 'विषय मार्गदर्शन';
  }
  if (c == 'खेल-मनोरंजन') {
    if (n.contains('पहेली') || n.contains('प्रश्न') || n.contains('शब्द खेल')) return 'पहेली';
    return 'विषय मार्गदर्शन';
  }
  if (c == 'मोबाइल-तकनीक' || c == 'सुरक्षा-आपातकाल' || c == 'सुरक्षा-पैसा-ऐप') return 'विषय मार्गदर्शन';
  if (c == 'घर खर्च-बचत') return 'बचत सुझाव';
  if (c == 'रोजमर्रा-घर') {
    if (n.contains('घरेलू सेवा बुकिंग') || n.contains('घर खर्च सारांश')) return 'विषय मार्गदर्शन';
    return 'घरेलू सुझाव';
  }
  if (c == 'सेहत') {
    if (n.contains('शिविर') || n.contains('सेवा खोज') || n.contains('आपात स्वास्थ्य') || n.contains('रक्तदान') || n.contains('स्वास्थ्य बीमा')) return 'विषय मार्गदर्शन';
    return 'स्वास्थ्य सुझाव';
  }
  if (c == 'पढ़ाई-करियर') {
    if (n.contains('गणित')) return 'गणित पहेली';
    if (n.contains('अंग्रेजी') || n.contains('विदेशी भाषा')) return 'अंग्रेजी शब्द';
    if (n.contains('प्रतियोगी परीक्षा') || n.contains('सामान्य ज्ञान')) return 'नौकरी सवाल';
    if (n.contains('पढ़ाई') || n.contains('अध्ययन') || n.contains('पुस्तक') || n.contains('अभ्यास') || n.contains('कक्षा')) return 'बच्चे की पढ़ाई';
    return 'विषय मार्गदर्शन';
  }
  if (c == 'सरकारी कागज') return 'सरकारी कागज';
  if (c == 'यात्रा-वाहन') {
    if (n.contains('यात्रा बजट') || n.contains('पैकिंग') || n.contains('तीर्थ यात्रा') || n.contains('दर्शन योजना') || n.contains('वरिष्ठ') || n.contains('परिवार यात्रा') || n.contains('यात्रा दस्तावेज') || n.contains('सड़क सुरक्षा')) return 'यात्रा सुझाव';
    return 'विषय मार्गदर्शन';
  }
  return 'विषय मार्गदर्शन';
}

class DailyUpdateEngine {
  DailyUpdateEngine._();
  static final instance=DailyUpdateEngine._();
  static const _weatherUri='https://api.open-meteo.com/v1/forecast?latitude=29.9457&longitude=78.1642&current=temperature_2m,relative_humidity_2m,precipitation,weather_code,wind_speed_10m&timezone=Asia%2FKolkata';
  static const Map<String,List<String>> _contentSeeds = {
    'विषय मार्गदर्शन': [
      'किसी भी सेवा या योजना की जानकारी लेते समय तारीख, पात्रता और आधिकारिक स्रोत जाँचें।',
      'किसी भी आवेदन से पहले जरूरी दस्तावेजों की सूची तैयार रखें और नाम की वर्तनी मिलाएँ।',
      'स्थानीय सेवा चुनने से पहले काम, स्थान, समय और कुल लागत स्पष्ट कर लें।',
      'निजी जानकारी केवल जरूरी होने पर और सहमति के साथ साझा करें।',
      'किसी भी भुगतान से पहले लाभार्थी का नाम और राशि दोबारा जाँचें।',
      'फोन पर मिले अनजान लिंक से ऐप या दस्तावेज डाउनलोड न करें।',
      'महत्वपूर्ण रसीद, आवेदन संख्या और तारीख सुरक्षित रखें।',
      'किसी सेवा की शर्त समझ न आए तो पुष्टि होने तक सहमति न दें।',
      'बच्चों और बुजुर्गों के जरूरी संपर्क नंबर परिवार के साथ साझा रखें।',
      'खरीदारी से पहले गुणवत्ता, मात्रा, वापसी शर्त और कुल कीमत की तुलना करें।',
      'किसी काम का अनुमान लिखित में लें और काम पूरा होने पर जाँच करें।',
      'सरकारी सुविधा के लिए आधिकारिक विभाग या पोर्टल की जानकारी को प्राथमिकता दें।',
      'यात्रा से पहले पहचान पत्र, जरूरी दवाएँ और आपात संपर्क तैयार रखें।',
      'वाहन या कारीगर बुक करने से पहले पहचान और काम का दायरा स्पष्ट करें।',
      'नियमित कामों के लिए छोटी चेकलिस्ट बनाकर पूरा होने पर निशान लगाएँ।',
      'किसी भी दस्तावेज की मूल प्रति अनजान व्यक्ति को न सौंपें।',
      'ऑनलाइन खाते में अलग और मजबूत पासवर्ड रखें तथा OTP किसी को न बताएँ।',
      'काम या नौकरी के नाम पर पहले से शुल्क माँगने वालों की जाँच करें।',
      'समय-सीमा वाली सूचना में तारीख और समय क्षेत्र आधिकारिक स्रोत से मिलाएँ।',
      'परिवार के बजट में जरूरी खर्च, बचत और आपात राशि अलग रखें।',
      'मौसम या यातायात की लाइव स्थिति के लिए यात्रा से ठीक पहले विश्वसनीय स्रोत देखें।',
      'दवा या स्वास्थ्य सलाह के मामले में योग्य स्वास्थ्यकर्मी से पुष्टि करें।',
      'किसी मैच या परिचय से पहले दोनों पक्षों की स्पष्ट सहमति जरूरी है।',
      'सेवा प्रदाता से काम शुरू होने से पहले जिम्मेदारी और भुगतान शर्त लिखित में तय करें।',
      'कृषि सामग्री खरीदने से पहले फसल, मिट्टी और स्थानीय मौसम के अनुसार सलाह लें।',
      'दुकान का दैनिक हिसाब उसी दिन दर्ज करने से गलती कम होती है।',
      'किसी योजना की पात्रता समय और राज्य के अनुसार बदल सकती है; आवेदन से पहले पुष्टि करें।',
      'किसी भी शिकायत में तारीख, संदर्भ संख्या और संबंधित प्रमाण सुरक्षित रखें।',
      'आपात स्थिति में स्थानीय प्रशासन या आधिकारिक आपातकालीन सेवा से संपर्क करें।',
      'यह स्थायी सामान्य मार्गदर्शन है; वर्तमान दर, भर्ती, समय-सारणी या नई घोषणा का लाइव दावा नहीं है।',
    ],
    "सुविचार": [
      "ईमानदारी से कमाया छोटा लाभ, छल से मिले बड़े लाभ से श्रेष्ठ है।",
      "समय पर किया गया छोटा काम, आखिरी समय की बड़ी भागदौड़ बचाता है।",
      "ज्ञान बाँटने से घटता नहीं, समझ और मजबूत होती है।",
      "वचन देने से पहले अपनी क्षमता और समय दोनों तौलें।",
      "सम्मान वही टिकता है जो व्यवहार में रोज दिखाई दे।",
      "गलती स्वीकारना सुधार की शुरुआत है, कमजोरी नहीं।",
      "कठिन काम को छोटे चरणों में बाँटने से रास्ता साफ होता है।",
      "दूसरों की सफलता से सीखें, अपनी दिशा न खोएँ।",
      "साफ हिसाब भरोसे की नींव बनाता है।",
      "धैर्य का अर्थ रुकना नहीं, सही दिशा में लगे रहना है।",
      "सच्ची मदद वह है जो सामने वाले की गरिमा बनाए रखे।",
      "बात सुनने के बाद उत्तर देना समझदारी है।",
      "स्वास्थ्य, संबंध और समय धन से भी बड़ी पूँजी हैं।",
      "जो काम आज पूरा हो सकता है, उसे अनावश्यक न टालें।",
      "किसी निर्णय का असर परिवार और भविष्य दोनों पर सोचें।",
      "नियमित अभ्यास प्रतिभा को कौशल में बदलता है।",
      "कमाई का सम्मान तभी है जब खर्च भी जिम्मेदारी से हो।",
      "विश्वास धीरे बनता है और लापरवाही से टूटता है।",
      "सवाल पूछना सीखने का साहसी तरीका है।",
      "सफलता में सहयोगियों का योगदान याद रखें।",
      "किसी की अनुपस्थिति में भी उसके सम्मान की रक्षा करें।",
      "सही जानकारी के बिना तेज निर्णय जोखिम बढ़ाता है।",
      "बदलाव को समझकर अपनाना प्रगति का हिस्सा है।",
      "परिश्रम के साथ विश्राम भी जरूरी है।",
      "अपनी सीमा पहचानना बेहतर योजना बनाने में मदद करता है।",
      "परिवार के साथ बिताया ध्यानपूर्ण समय संबंध मजबूत करता है।",
      "छोटी बचत नियमित हो तो बड़ा सहारा बनती है।",
      "काम की गुणवत्ता, केवल उसकी गति से नहीं आँकी जाती।",
      "कृतज्ञता रोजमर्रा की छोटी खुशियाँ दिखाती है।",
      "न्यायपूर्ण व्यवहार से ही लंबे समय का भरोसा बनता है।",
    ],
    "कहानी": [
      "कुम्हार ने टेढ़े घड़े को फेंका नहीं; उसे पौधे का गमला बनाया और उसकी उपयोगिता लौट आई।",
      "एक बच्चा रोज पुस्तकालय की एक किताब पढ़ता रहा; साल के अंत में उसका ज्ञान पूरे गाँव के काम आया।",
      "दो दुकानदारों ने रास्ते की नाली मिलकर साफ की; दोनों की दुकानों में पानी भरना बंद हुआ।",
      "किसान ने मिट्टी की जाँच कराई और उसी के अनुसार खाद डाली; अगली फसल में अनावश्यक खर्च घटा।",
      "दादी ने खर्च की छोटी डायरी रखी; महीने के अंत में परिवार को बचत का रास्ता दिखा।",
      "बस में मिले बटुए को युवक ने टिकट काउंटर पर जमा किया; मालिक को जरूरी कागज वापस मिले।",
      "कारीगर ने ग्राहक को देरी पहले ही बता दी; ग्राहक ने नया समय स्वीकार किया और विवाद नहीं हुआ।",
      "बच्ची ने पौधे पर नाम की पट्टी लगाई; पूरी कक्षा ने उसकी देखभाल की जिम्मेदारी बाँटी।",
      "एक परिवार ने आपात संपर्क कागज पर भी लिखे; फोन बंद होने पर पड़ोसी से मदद मिल गई।",
      "मजदूर ने काम शुरू करने से पहले माप दोबारा लिया; सामग्री और समय दोनों बचे।",
      "शिक्षक ने कठिन सवाल को चित्र से समझाया; जिन बच्चों को डर लगता था वे भी हल करने लगे।",
      "महिला समूह ने मिलकर अचार बनाया और लागत लिखी; सही कीमत तय होने से मेहनत का उचित मूल्य मिला।",
      "बुजुर्ग ने दवाओं के डिब्बे पर समय लिखा; घर के सदस्य भी खुराक याद रखने लगे।",
      "दुकानदार ने खराब सामान अलग रखा; ग्राहक को सही वस्तु मिली और दुकान की साख बनी रही।",
      "यात्री ने टिकट का स्क्रीनशॉट और पहचान पत्र अलग सुरक्षित रखे; नेटवर्क न होने पर भी यात्रा आसान रही।",
      "एक किशोर ने अजनबी लिंक पर क्लिक नहीं किया; बैंक का संदेश सीधे बैंक ऐप में जाँचकर धोखा टल गया।",
      "गाँव की बैठक में सबने पानी के उपयोग का समय बाँटा; कम दबाव की समस्या घट गई।",
      "एक छात्रा ने रोज पाँच नए शब्द लिखे; महीने भर में उसका लेखन अधिक स्पष्ट हो गया।",
      "परिवार ने भोजन की साप्ताहिक सूची बनाई; सब्जियाँ खराब होने से बचीं और खर्च घटा।",
      "मिस्त्री ने ग्राहक को सामग्री की रसीद दी; बाद में मात्रा पर विवाद नहीं हुआ।",
      "दो मित्रों ने परीक्षा की तैयारी में एक-दूसरे को प्रश्न समझाए; दोनों की कमजोरियाँ सामने आईं।",
      "युवक ने नौकरी आवेदन की अंतिम तारीख कैलेंडर में लिखी; दस्तावेज समय पर जमा हो गए।",
      "माँ ने बच्चे को गलती का कारण समझने दिया; अगली बार उसने खुद सही तरीका चुना।",
      "एक यात्री ने बुजुर्ग के लिए सीट छोड़ी; थोड़ी सुविधा ने पूरे सफर को सहज बना दिया।",
      "किसान ने खेत के एक हिस्से में नई किस्म का परीक्षण किया; पूरे खेत का जोखिम लिए बिना परिणाम समझा।",
      "एक परिवार ने बिजली उपकरण बंद करने की आदत बनाई; बिल में कमी आई।",
      "कारीगर ने अपने काम की तस्वीरें अनुमति लेकर रखीं; नए ग्राहक को गुणवत्ता का प्रमाण मिला।",
      "लड़की ने खेल के बाद पानी और आराम का समय रखा; अभ्यास नियमित और सुरक्षित रहा।",
      "समूह ने रक्तदान शिविर की सूचना सत्यापित अस्पताल से ली; लोगों को सही स्थान और समय मिला।",
      "दुकान ने उधार का लिखित हिसाब रखा; भुगतान की तारीख पर गलतफहमी नहीं हुई।",
    ],
    "पहेली": [
      "ऐसी कौन सी चीज है जो जितनी बाँटो उतनी बढ़ती है? उत्तर: ज्ञान।",
      "दाँत हैं पर काटती नहीं; बाल सँवारती है। उत्तर: कंघी।",
      "पानी में जन्मती है और पानी में ही घुल जाती है। उत्तर: नमक।",
      "बिना पैर के चलती है और समय बताती है। उत्तर: घड़ी।",
      "कागज पर रहती है, पर बोलती नहीं; रास्ता दिखाती है। उत्तर: नक्शा।",
      "खोलो तो दुनिया दिखे, बंद करो तो अँधेरा। उत्तर: खिड़की।",
      "एक घर में बारह कमरे, हर कमरे में दिन। उत्तर: साल के बारह महीने।",
      "जितना निकालो उतना बड़ा होता जाता है। उत्तर: गड्ढा।",
      "सिर है, पूँछ है, पर शरीर नहीं। उत्तर: सिक्का।",
      "बिना मुँह के संदेश पहुँचाती है। उत्तर: चिट्ठी।",
      "सुबह चार, दोपहर दो, शाम तीन पैरों पर कौन चलता है? उत्तर: मनुष्य (जीवन के चरणों का रूपक)।",
      "खुद गीली होकर दूसरों को सुखाती है। उत्तर: तौलिया।",
      "काली पट्टी पर सफेद निशान छोड़ती है। उत्तर: चॉक।",
      "न हाथ, न पैर, फिर भी दरवाजा खोलती है। उत्तर: चाबी।",
      "ऐसी कौन सी चीज है जो टूटे तो आवाज नहीं करती? उत्तर: वादा।",
      "एक आँख है पर देखती नहीं। उत्तर: सुई।",
      "जितना जलती है उतनी छोटी होती है। उत्तर: मोमबत्ती।",
      "दिन में छिपती, रात में चमकती; आसमान में दिखती। उत्तर: तारा।",
      "बिना पंख उड़ती है और बिना आँख रोती है। उत्तर: बादल।",
      "कई पन्ने हैं, पर पेड़ नहीं; ज्ञान देती है। उत्तर: किताब।",
      "नदी नहीं, फिर भी बहती है; समय के साथ चलती है। उत्तर: घड़ी की सुई।",
      "बंद डिब्बे में मीठी आवाज; खोलो तो संगीत। उत्तर: संगीत-बॉक्स।",
      "खुद स्थिर रहती है, पर दिशा बताती है। उत्तर: कम्पास।",
      "चार पैर हैं, चलती नहीं; उस पर भोजन रखा जाता है। उत्तर: मेज।",
      "सर्दी में काम आती, गर्मी में रख दी जाती। उत्तर: रजाई।",
      "जिसे लिखो तो मिटती है, जिसे बोलो तो फैलती है। उत्तर: अफवाह।",
      "एक डंडी पर कई रंग, बारिश के बाद आसमान में। उत्तर: इंद्रधनुष।",
      "मुँह नहीं फिर भी पानी पीता है। उत्तर: पौधा।",
      "बिना ताले का घर, भीतर पीला खजाना। उत्तर: अंडा।",
      "नापने में काम आए, खुद लंबाई नहीं। उत्तर: फीता।",
    ],
    "श्लोक": [
      "कर्मण्येवाधिकारस्ते मा फलेषु कदाचन। — भगवद्गीता 2.47",
      "योगस्थः कुरु कर्माणि सङ्गं त्यक्त्वा धनञ्जय। — भगवद्गीता 2.48",
      "विद्या ददाति विनयं विनयाद् याति पात्रताम्। — नीतिश्लोक",
      "सर्वे भवन्तु सुखिनः सर्वे सन्तु निरामयाः। — शान्ति प्रार्थना",
      "असतो मा सद्गमय तमसो मा ज्योतिर्गमय। — बृहदारण्यक उपनिषद्",
      "माता भूमिः पुत्रोऽहं पृथिव्याः। — अथर्ववेद 12.1.12",
      "सत्यं वद धर्मं चर। — तैत्तिरीय उपनिषद्",
      "आ नो भद्राः क्रतवो यन्तु विश्वतः। — ऋग्वेद 1.89.1",
      "उद्यमेन हि सिद्ध्यन्ति कार्याणि न मनोरथैः। — नीतिश्लोक",
      "न हि ज्ञानेन सदृशं पवित्रमिह विद्यते। — भगवद्गीता 4.38",
      "अहिंसा परमो धर्मः। — महाभारत में प्रसिद्ध उक्ति",
      "श्रद्धावाँल्लभते ज्ञानम्। — भगवद्गीता 4.39",
      "समत्वं योग उच्यते। — भगवद्गीता 2.48",
      "यतो धर्मस्ततो जयः। — महाभारत",
      "आत्मनः प्रतिकूलानि परेषां न समाचरेत्। — हितोपदेश परंपरा",
      "मित्रस्य चक्षुषा समीक्षामहे। — यजुर्वेद 36.18",
      "शरीरमाद्यं खलु धर्मसाधनम्। — कुमारसम्भव 5.33",
      "न चोरहार्यं न च राजहार्यं विद्याधनं सर्वधनप्रधानम्। — नीतिश्लोक",
      "अयं निजः परो वेति गणना लघुचेतसाम्। — महोपनिषद् 6.71",
      "परोपकाराय फलन्ति वृक्षाः। — नीतिश्लोक",
      "आहारनिद्राभयमैथुनं च सामान्यमेतत् पशुभिर्नराणाम्। — हितोपदेश",
      "काकचेष्टा बकध्यानं श्वाननिद्रा तथैव च। — विद्यार्थी पंचलक्षण",
      "धर्मो रक्षति रक्षितः। — मनुस्मृति में प्रसिद्ध वाक्य",
      "नास्ति विद्यासमं चक्षुः। — नीतिश्लोक",
      "सत्यमेव जयते नानृतम्। — मुण्डक उपनिषद् 3.1.6",
      "मधुरवाणी मनुष्य का आभूषण है — संस्कृत भावार्थ",
      "क्षमा वीरस्य भूषणम्। — नीतिवचन",
      "दानेन पाणिर्न तु कङ्कणेन। — नीतिश्लोक",
      "अतिथि देवो भव। — तैत्तिरीय उपनिषद्",
      "शुभं करोति कल्याणम् आरोग्यं धनसंपदा। — दीप प्रार्थना",
    ],
    "चौपाई": [
      "परहित सरिस धरम नहि भाई। पर पीड़ा सम नहि अधमाई।",
      "धीरज धरम मित्र अरु नारी। आपद काल परखिए चारी।",
      "करम प्रधान विश्व करि राखा। जो जस करइ सो तस फल चाखा।",
      "बड़े भाग मानुष तनु पावा। सुर दुर्लभ सब ग्रंथन्हि गावा।",
      "सिया राममय सब जग जानी। करउँ प्रनाम जोरि जुग पानी।",
      "जाकी रही भावना जैसी। प्रभु मूरति तिन्ह देखी तैसी।",
      "होइहि सोइ जो राम रचि राखा। को करि तर्क बढ़ावै साखा।",
      "मुखिया मुखु सो चाहिए खान पान कहुँ एक। पालइ पोषइ सकल अंग तुलसी सहित विवेक।",
      "दैहिक दैविक भौतिक तापा। राम राज नहिं काहुहि ब्यापा।",
      "सब नर करहिं परस्पर प्रीती। चलहिं स्वधर्म निरत श्रुति नीती।",
      "पराधीन सपनेहुँ सुखु नाहीं।",
      "संत हृदय नवनीत समाना। कहा कविन्ह परि कहै न जाना।",
      "जिन्ह कें रही भावना जैसी। तिन्ह प्रभु मूरति देखी तैसी।",
      "सुनहु भरत भावी प्रबल बिलखि कहेउ मुनिनाथ।",
      "जासु राज प्रिय प्रजा दुखारी। सो नृपु अवसि नरक अधिकारी।",
      "बिनु सत्संग बिबेक न होई। राम कृपा बिनु सुलभ न सोई।",
      "साधु चरित सुभ चरित कपासू। निरस बिसद गुनमय फल जासू।",
      "सेवक कर पद नयन से मुख सो साहिबु होइ। तुलसी प्रीति कि रीति सुनि सुकबि सराहहिं सोइ।",
      "जहाँ सुमति तहँ संपति नाना। जहाँ कुमति तहँ बिपति निदाना।",
      "सचिव बैद गुरु तीनि जौं प्रिय बोलहिं भय आस। राज धर्म तन तीनि कर होइ बेगिहीं नास।",
      "रामहि केवल प्रेमु पिआरा। जानि लेउ जो जाननिहारा।",
      "जड़ चेतन जग जीव जत सकल राममय जानि।",
      "परम धर्म श्रुति बिदित अहिंसा। पर निंदा सम अघ न गरीसा।",
      "बिनु पग चलइ सुनइ बिनु काना। कर बिनु कर्म करइ बिधि नाना।",
      "मंगल भवन अमंगल हारी। द्रवउ सो दसरथ अजिर बिहारी।",
      "रघुकुल रीति सदा चलि आई। प्राण जाए पर वचन न जाई।",
      "नहिं दरिद्र सम दुख जग माहीं। संत मिलन सम सुख जग नाहीं।",
      "कबहुँक करि करुना नर देही। देत ईस बिनु हेतु सनेही।",
      "जिन्ह हरि कथा सुनी नहिं काना। श्रवन रंध्र अहिभवन समाना।",
      "सकल पदारथ हैं जग माहीं। कर्महीन नर पावत नाहीं।",
    ],
    "सरकारी कागज": [
      "आधार में नाम या जन्मतिथि सुधार के लिए Aadhaar Seva Kendra पर मूल पहचान/जन्मतिथि प्रमाण दें; अपडेट रसीद का URN सुरक्षित रखें।",
      "आधार में मोबाइल नंबर बदलने के लिए केंद्र पर बायोमेट्रिक सत्यापन कराएँ; यह सामान्य ऑनलाइन अपडेट नहीं है।",
      "आधार पता अपडेट के लिए UIDAI की स्वीकार्य POA सूची का दस्तावेज दें; दस्तावेज पर नाम और पता स्पष्ट होना चाहिए।",
      "PAN नया बनवाने के लिए Protean या UTIITSL के अधिकृत आवेदन में पहचान, पता और जन्मतिथि प्रमाण दें।",
      "PAN में सुधार के लिए मौजूदा PAN नंबर और सही विवरण वाला सहायक प्रमाण लगाएँ; दूसरा PAN न बनवाएँ।",
      "मतदाता सूची में नया नाम जोड़ने के लिए 18 वर्ष की पात्रता पर Form 6 और आयु/निवास प्रमाण जमा करें।",
      "मतदाता विवरण या पता बदलने के लिए Form 8 Voters’ Service Portal या BLO के माध्यम से दें।",
      "राशन कार्ड में सदस्य जोड़ने के लिए राज्य खाद्य विभाग/ई-PDS में परिवार पहचान, सदस्य का पहचान प्रमाण और संबंध विवरण दें।",
      "राशन कार्ड में पता बदलने के लिए नए पते का प्रमाण और पुराने कार्ड का विवरण राज्य के खाद्य कार्यालय में दें।",
      "आय प्रमाणपत्र के लिए राज्य e-District या तहसील में पहचान, निवास और आय के समर्थन दस्तावेज दें।",
      "जाति प्रमाणपत्र के लिए राज्य के सक्षम अधिकारी/तहसील में आवेदन, पहचान, निवास और उपलब्ध पारिवारिक/पूर्व प्रमाण दें।",
      "निवास प्रमाणपत्र के लिए e-District/तहसील में पहचान और वर्तमान पते का प्रमाण जमा करें; राज्यवार नियम अलग हो सकते हैं।",
      "जन्म प्रमाणपत्र जन्म-स्थान के नगर निकाय या ग्राम पंचायत के Registrar of Births and Deaths से माँगें।",
      "मृत्यु प्रमाणपत्र मृत्यु दर्ज करने वाले स्थानीय Registrar से लें; अस्पताल/चिकित्सा रिकॉर्ड सहायक प्रमाण हो सकता है।",
      "विवाह पंजीकरण के लिए स्थानीय विवाह रजिस्ट्रार/राज्य पोर्टल में पहचान, आयु, पता, विवाह प्रमाण और गवाहों के विवरण दें।",
      "ई-श्रम पंजीकरण 16 वर्ष से अधिक असंगठित कामगार कर सकते हैं, यदि वे आयकरदाता या EPFO/ESIC सदस्य नहीं हैं; Aadhaar-लिंक मोबाइल और बैंक विवरण से पोर्टल/CSC पर निःशुल्क आवेदन करें।",
      "श्रमिक कल्याण बोर्ड कार्ड के लिए अपने राज्य के श्रम विभाग में काम/निर्माण कार्य का प्रमाण, पहचान, बैंक और निवास दस्तावेज दें।",
      "आयुष्मान कार्ड के लिए पहले PM-JAY/राज्य सूची में परिवार की पात्रता खोजें; पात्र होने पर Aadhaar और राशन/परिवार पहचान से Ayushman Mitra/CSC पर e-KYC कराएँ।",
      "ड्राइविंग लाइसेंस के लिए Parivahan Sarathi पर राज्य चुनें; आयु प्रमाण, पता प्रमाण, फोटो/हस्ताक्षर और निर्धारित टेस्ट की प्रक्रिया पूरी करें।",
      "वाहन RC में पता बदलने के लिए Parivahan/Vahan में आवेदन, RC, बीमा, PUC और नए पते का प्रमाण दें।",
      "पासपोर्ट के लिए Passport Seva पर आवेदन करें; जन्मतिथि, वर्तमान पता और पहचान के मूल दस्तावेज़ पुलिस सत्यापन के लिए तैयार रखें।",
      "बैंक KYC अपडेट के लिए बैंक शाखा या सुरक्षित बैंक ऐप में PAN/Form 60, पहचान और पता प्रमाण दें; PIN/OTP कर्मचारी को न बताएं।",
      "वृद्धावस्था पेंशन के लिए राज्य/NSAP की आयु और आय शर्तें देखें; आयु प्रमाण, निवास, बैंक खाता और फोटो के साथ पंचायत/नगर निकाय में आवेदन करें।",
      "किसान पंजीकरण में भूमि रिकॉर्ड, Aadhaar, बैंक विवरण और मोबाइल नंबर दें; राज्य कृषि विभाग/CSC का माध्यम राज्य के अनुसार बदलता है।",
      "भूमि रिकॉर्ड की नकल के लिए राज्य के भूलेख पोर्टल या तहसील में खसरा/खतौनी, जिला, तहसील और गाँव का विवरण खोजें।",
      "बिजली कनेक्शन के लिए DISCOM कार्यालय/आधिकारिक पोर्टल पर स्वामित्व या किरायेदारी प्रमाण, पहचान और वायरिंग निरीक्षण की शर्तें पूरी करें।",
      "पानी कनेक्शन के लिए नगर निकाय/जल बोर्ड में संपत्ति/किरायेदारी प्रमाण, पहचान और निर्धारित शुल्क के साथ आवेदन दें।",
      "दुकान/व्यापार लाइसेंस के लिए नगर निकाय में व्यवसाय पता, मालिक पहचान, किरायेदारी/स्वामित्व और गतिविधि विवरण जमा करें।",
      "GST पंजीकरण की जरूरत टर्नओवर और कारोबार के प्रकार पर निर्भर है; GST पोर्टल पर PAN, व्यवसाय पता, बैंक और प्रमोटर विवरण से आवेदन करें।",
      "Udyam पंजीकरण सूक्ष्म/लघु/मध्यम उद्यम के लिए सरकारी पोर्टल पर Aadhaar और PAN आधारित निःशुल्क प्रक्रिया है; किसी एजेंट को अनिवार्य शुल्क न दें।",
    ],
    "घरेलू सुझाव": [
      "कच्चे और पके भोजन के लिए अलग चॉपिंग बोर्ड रखें ताकि संक्रमण न फैले।",
      "फ्रिज में पका भोजन ढककर रखें और लंबे समय तक कमरे के तापमान पर न छोड़ें।",
      "पीने का पानी साफ, ढके बर्तन में रखें और पानी निकालने का बर्तन रोज धोएँ।",
      "रसोई गैस जलाने से पहले गंध जाँचें; गैस की गंध पर स्विच न चलाएँ और रेगुलेटर बंद कर बाहर जाएँ।",
      "गीले हाथों से स्विच या बिजली उपकरण न छुएँ।",
      "बिजली के तार में कट दिखे तो टेप लगाकर उपयोग जारी न रखें; बिजलीकर्मी से बदलवाएँ।",
      "बाथरूम का फर्श उपयोग के बाद सुखाएँ और फिसलन रोकने वाली चटाई रखें।",
      "सफाई के रसायन मूल डिब्बे में और बच्चों की पहुँच से दूर रखें।",
      "ब्लीच और एसिड/टॉयलेट क्लीनर कभी न मिलाएँ; जहरीली गैस बन सकती है।",
      "कूड़े में गीला और सूखा कचरा अलग रखें; स्थानीय निकाय के नियम मानें।",
      "किचन स्पंज को नियमित बदलें और उपयोग के बाद सूखने दें।",
      "पानी की टंकी ढकें और तय अंतराल पर सफाई कराएँ।",
      "मच्छर पनपने से रोकने के लिए कूलर और गमलों की ट्रे में जमा पानी हटाएँ।",
      "दाल और अनाज को सूखे, साफ, ढक्कन वाले डिब्बों में रखें।",
      "बचे भोजन पर पकाने की तारीख लिखें और पहले रखा भोजन पहले उपयोग करें।",
      "फ्रिज का तापमान ठंडा रखें और कच्चा मांस/सब्जी अलग रखें।",
      "चाकू को बच्चों की पहुँच से दूर और सुरक्षित रैक में रखें।",
      "प्रेशर कुकर खोलने से पहले भाप पूरी निकलने दें।",
      "मोमबत्ती या दीया पर्दे और कागज से दूर स्थिर जगह पर रखें।",
      "इस्त्री का काम पूरा होते ही प्लग निकालें और ठंडी होने पर रखें।",
      "घरेलू प्राथमिक सहायता पेटी में पट्टी, साफ गॉज और जरूरी संपर्क रखें।",
      "दवा की समाप्ति तिथि देखें और बच्चों के सामने दवा को मिठाई न कहें।",
      "घर के मुख्य दरवाजे और सीढ़ियों पर पर्याप्त रोशनी रखें।",
      "गर्म तेल में पानी की बूँद न डालें; छींटे से जलने का खतरा रहता है।",
      "रसोई में आग लगे तो तेल की आग पर पानी न डालें; गैस बंद करें और ढक्कन से ढकें यदि सुरक्षित हो।",
      "कपड़े सुखाने की जगह में हवा का आवागमन रखें ताकि सीलन न बने।",
      "घर की सफाई ऊपर से नीचे करें ताकि धूल साफ सतह पर दोबारा न गिरे।",
      "पीने के पानी के फिल्टर की सर्विस निर्माता के निर्देशानुसार करें।",
      "घर से निकलते समय गैस, नल और अनावश्यक बिजली उपकरण जाँचें।",
      "आपातकालीन नंबर और घर का पता कागज पर भी लिखकर सुलभ स्थान पर रखें।",
    ],
    "व्रत-त्यौहार": [
      "सफला एकादशी का व्रत पौष कृष्ण पक्ष में आता है; 2027 में दिल्ली पंचांग के अनुसार 3 जनवरी है।",
      "लोहड़ी उत्तर भारत में 14 जनवरी 2027 को मनाई जाएगी; अग्नि के आसपास सुरक्षा दूरी रखें।",
      "मकर संक्रांति 15 जनवरी 2027 को है; स्नान-दान की परंपराएँ क्षेत्रानुसार बदलती हैं।",
      "पोंगल 15 जनवरी 2027 से जुड़ा फसल पर्व है; चार दिन की परंपरा तमिल घरों में अलग-अलग रूप लेती है।",
      "पौष पुत्रदा एकादशी 18 जनवरी 2027 को है; पारण का समय स्थानीय पंचांग से लें।",
      "पौष पूर्णिमा 22 जनवरी 2027 को है; स्नान और दान की परंपरा स्थानानुसार रहती है।",
      "सकट चौथ 25 जनवरी 2027 को है; चंद्रोदय का समय शहर के अनुसार देखें।",
      "गणतंत्र दिवस 26 जनवरी को राष्ट्रीय पर्व है; विद्यालय/संस्था के स्थानीय कार्यक्रम का समय अलग हो सकता है।",
      "एकादशी व्रत में तिथि आरंभ और पारण समय सूर्योदय तथा स्थान से प्रभावित होते हैं।",
      "प्रदोष व्रत त्रयोदशी की संध्या से जुड़ा है; स्थानीय सूर्यास्त के अनुसार पूजा समय तय करें।",
      "अमावस्या की तिथि चंद्र गणना से तय होती है; श्राद्ध/तर्पण के नियम परिवार परंपरा से लें।",
      "पूर्णिमा व्रत में चंद्रोदय और तिथि-व्याप्ति का महत्व है; केवल अंग्रेजी तारीख देखकर निर्णय न लें।",
      "मासिक शिवरात्रि कृष्ण चतुर्दशी की रात्रि में आती है; पूजा निशीथ काल स्थानीय पंचांग से देखें।",
      "संकष्टी चतुर्थी का व्रत चंद्रोदय के बाद चंद्र दर्शन से जुड़ा है; बादल होने पर स्थानीय परंपरा पूछें।",
      "नवरात्रि वर्ष में चैत्र और आश्विन के प्रमुख पर्व हैं; दिसंबर में इसे आगामी पर्व बताकर न दिखाएँ।",
      "दीपावली अमावस्या के आसपास आती है; लक्ष्मी पूजन मुहूर्त शहर और तिथि से तय होता है।",
      "होली फाल्गुन पूर्णिमा से जुड़ी है; होलिका दहन और रंगोत्सव की तारीखें पंचांग से तय करें।",
      "राम नवमी चैत्र शुक्ल नवमी को आती है; मध्याह्न पूजा समय स्थानीय पंचांग से देखें।",
      "जन्माष्टमी भाद्रपद कृष्ण अष्टमी से जुड़ी है; स्मार्त और वैष्णव तिथियों में अंतर हो सकता है।",
      "गणेश चतुर्थी भाद्रपद शुक्ल चतुर्थी को मनाई जाती है; चंद्र दर्शन निषेध का समय स्थानीय पंचांग से लें।",
      "रक्षाबंधन श्रावण पूर्णिमा पर है; भद्रा काल का विचार क्षेत्रीय पंचांग से करें।",
      "नाग पंचमी श्रावण शुक्ल पंचमी को आती है; पूजा की स्थानीय परंपरा का पालन करें।",
      "तीज के पर्व अलग-अलग क्षेत्रों में अलग तिथियों और नामों से मनाए जाते हैं; स्थान चुनकर कैलेंडर देखें।",
      "करवा चौथ कार्तिक कृष्ण चतुर्थी को मनाया जाता है; चंद्रोदय समय शहरानुसार बदलता है।",
      "धनतेरस कार्तिक कृष्ण त्रयोदशी को आता है; खरीदारी शुभ मुहूर्त परंपरा के अनुसार करें।",
      "भाई दूज दीपावली के बाद द्वितीया को मनाई जाती है; तिथि-व्याप्ति स्थानीय पंचांग से जाँचें।",
      "बसंत पंचमी माघ शुक्ल पंचमी को आती है; सरस्वती पूजा का समय स्थानीय सूर्योदय से जुड़ सकता है।",
      "महाशिवरात्रि फाल्गुन कृष्ण चतुर्दशी की रात्रि का पर्व है; निशीथ पूजा का समय शहर के अनुसार लें।",
      "गुरु पूर्णिमा आषाढ़ पूर्णिमा को गुरु सम्मान के रूप में मनाई जाती है।",
      "छठ पूजा कार्तिक शुक्ल षष्ठी के आसपास होती है; सूर्यास्त और सूर्योदय अर्घ्य का स्थानीय समय देखें।",
    ],
    "सरकारी योजना": [
      "ई-श्रम: 16 वर्ष से अधिक असंगठित कामगार आवेदन कर सकते हैं, यदि वे आयकरदाता या EPFO/ESIC सदस्य नहीं हैं; Aadhaar-लिंक मोबाइल से पोर्टल/CSC पर निःशुल्क पंजीकरण करें।",
      "PM-KISAN: पात्र भूमि-धारक किसान परिवार को ₹6,000 सालाना तीन किस्तों में मिलते हैं; संस्थागत भूमि-धारक और निर्धारित उच्च-आय श्रेणियाँ बाहर हैं।",
      "PM-KISAN आवेदन में Aadhaar, बैंक विवरण, मोबाइल और भूमि रिकॉर्ड लगते हैं; आधिकारिक पोर्टल के New Farmer Registration या CSC से आवेदन करें।",
      "PM-KISAN में eKYC जरूरी है; OTP आधारित प्रक्रिया या CSC बायोमेट्रिक से पूरी करें।",
      "आयुष्मान भारत PM-JAY में पात्र परिवार को सूचीबद्ध अस्पताल में प्रति वर्ष ₹5 लाख तक अस्पताल उपचार कवर मिलता है; पहले लाभार्थी सूची में नाम खोजें।",
      "PM-JAY कार्ड के लिए पात्रता मिलने पर Aadhaar और राशन/परिवार पहचान से Ayushman Mitra या CSC पर e-KYC कराएँ।",
      "प्रधानमंत्री उज्ज्वला योजना: 18 वर्ष या अधिक आयु की महिला गरीब परिवार से तभी पात्र है जब उसी परिवार में किसी सदस्य के नाम LPG कनेक्शन न हो। KYC फॉर्म, आवेदिका और वयस्क परिवार सदस्यों के Aadhaar, राशन कार्ड/परिवार संरचना प्रमाण, Aadhaar से अलग वर्तमान पता हो तो पता प्रमाण, बैंक पासबुक/रद्द चेक और वंचना घोषणा दें। चुने हुए LPG वितरक के पास KYC जमा करें। स्वीकृत लाभ में deposit-free LPG connection, पहला refill और stove शामिल हैं।",
      "प्रधानमंत्री जन-धन योजना में बैंक/बैंक मित्र पर मूल बचत खाता खुल सकता है; Aadhaar या मान्य KYC दस्तावेज और मोबाइल विवरण दें।",
      "अटल पेंशन योजना में प्रवेश आयु 18–40 वर्ष है; 1 अक्टूबर 2022 से आयकरदाता नया खाता नहीं खोल सकते। बैंक/डाकघर बचत खाता और ऑटो-डेबिट सहमति से आवेदन करें; 60 वर्ष से चुनी पेंशन ₹1,000–₹5,000 मासिक मिलती है।",
      "PM-SYM में 18–40 वर्ष के असंगठित कामगार, मासिक आय ₹15,000 तक और EPFO/ESIC/NPS सदस्यता के बिना, पात्र हो सकते हैं; CSC पर Aadhaar और बैंक विवरण दें।",
      "प्रधानमंत्री किसान मानधन छोटे/सीमांत किसानों के लिए अंशदायी पेंशन योजना है; आयु 18–40 और अधिकतम 2 हेक्टेयर कृषि भूमि की शर्त लागू है।",
      "प्रधानमंत्री सुरक्षा बीमा योजना में 18–70 वर्ष के बैंक/डाकघर खाताधारक सहमति से वार्षिक प्रीमियम पर दुर्घटना बीमा ले सकते हैं।",
      "प्रधानमंत्री जीवन ज्योति बीमा योजना में प्रवेश आयु 18–50 वर्ष है; बैंक खाते से वार्षिक प्रीमियम ऑटो-डेबिट की सहमति दें।",
      "PMAY-Gramin में ग्रामीण आवास-विहीन/कच्चे घर वाले परिवार सरकारी पात्रता सूची और बहिष्करण मानदंड से चुने जाते हैं; ग्राम पंचायत/ब्लॉक में स्थिति देखें।",
      "PMAY-Urban 2.0 में पात्र शहरी परिवार के पास भारत में पक्का मकान नहीं होना चाहिए; आय-वर्ग और घटक के अनुसार आवेदन नगर निकाय/आधिकारिक पोर्टल पर होता है।",
      "सुकन्या समृद्धि खाता 10 वर्ष से कम आयु की बालिका के नाम अभिभावक डाकघर/अधिकृत बैंक में खोल सकते हैं; जन्म प्रमाणपत्र और KYC दें।",
      "प्रधानमंत्री मातृ वंदना योजना में पात्र गर्भवती/स्तनपान कराने वाली महिलाओं को निर्धारित शर्तों पर सहायता मिलती है; आंगनवाड़ी/स्वास्थ्य केंद्र पर पंजीकरण कराएँ।",
      "राष्ट्रीय सामाजिक सहायता कार्यक्रम की वृद्धावस्था पेंशन में आयु और गरीबी मानदंड लागू हैं; राज्य के सामाजिक कल्याण विभाग/पंचायत से आवेदन प्रक्रिया लें।",
      "राष्ट्रीय छात्रवृत्ति पोर्टल पर योजना के अनुसार आय, अंक, श्रेणी और संस्थान की शर्तें होती हैं; OTR, अंकपत्र, आय प्रमाण और बैंक विवरण तैयार रखें।",
      "PM Vishwakarma में अधिसूचित पारंपरिक कारीगर/शिल्पकार पात्र व्यवसाय में स्वयं कार्यरत हों; CSC पर Aadhaar, बैंक और व्यवसाय विवरण से आवेदन करें।",
      "किसान क्रेडिट कार्ड के लिए बैंक में फसल/भूमि विवरण, पहचान और बैंक KYC दें; ऋण सीमा बैंक द्वारा फसल लागत के आधार पर तय होती है।",
      "राष्ट्रीय खाद्य सुरक्षा के राशन लाभ के लिए राज्य की पात्र परिवार सूची में नाम होना चाहिए; आवेदन राज्य खाद्य विभाग/राशन कार्यालय में करें।",
      "स्वनिधि योजना सड़क विक्रेताओं के लिए है; स्थानीय निकाय/टाउन वेंडिंग कमेटी का प्रमाण या अनुशंसा लेकर बैंक/पोर्टल माध्यम से आवेदन करें।",
      "मुद्रा ऋण सूक्ष्म गैर-कॉर्पोरेट व्यवसाय के लिए बैंक/NBFC/MFI में माँगा जाता है; व्यवसाय योजना, KYC और बैंक रिकॉर्ड दें; ऋण स्वीकृति बैंक जाँच पर निर्भर है।",
      "स्टैंड-अप इंडिया में पात्र SC/ST या महिला उद्यमी ग्रीनफील्ड उद्यम के लिए बैंक में परियोजना रिपोर्ट, KYC और श्रेणी प्रमाण सहित आवेदन करते हैं।",
      "PMEGP में नए सूक्ष्म उद्यम के लिए आयु 18 वर्ष से अधिक और परियोजना/शिक्षा मानदंड लागू हैं; KVIC के ऑनलाइन पोर्टल पर आवेदन करें।",
      "राष्ट्रीय ग्रामीण आजीविका मिशन में ग्रामीण गरीब परिवारों की महिला स्वयं सहायता समूह से जुड़कर बैंक लिंकेज और आजीविका सहायता मिल सकती है; ग्राम संगठन/ब्लॉक मिशन इकाई से संपर्क करें।",
      "पीएम पोषण योजना सरकारी/सहायता प्राप्त स्कूलों के पात्र बच्चों को विद्यालय में पका भोजन देती है; परिवार को अलग नकद आवेदन नहीं करना होता।",
      "आयुष्मान वय वंदना: 70 वर्ष या अधिक आयु के सभी वरिष्ठ नागरिक आय की परवाह किए बिना पात्र हैं; Aadhaar ही नामांकन दस्तावेज है और e-KYC Ayushman App, beneficiary.nha.gov.in या सूचीबद्ध अस्पताल में करें।",
      "किसी भी योजना में आवेदन से पहले पात्रता, दस्तावेज और लाभ की शर्त पढ़ें; दलाल को OTP, PIN या अग्रिम रिश्वत न दें।",
    ],
    "नौकरी सवाल": [
      "प्रश्न: भारतीय संविधान कब लागू हुआ? उत्तर: 26 जनवरी 1950।",
      "प्रश्न: 15 का 20 प्रतिशत कितना है? उत्तर: 3।",
      "प्रश्न: CPU का पूरा नाम क्या है? उत्तर: Central Processing Unit।",
      "प्रश्न: भारत की राजधानी क्या है? उत्तर: नई दिल्ली।",
      "प्रश्न: 12 गुणा 8 कितना है? उत्तर: 96।",
      "प्रश्न: जल का रासायनिक सूत्र क्या है? उत्तर: H₂O।",
      "प्रश्न: 1 किलोमीटर में कितने मीटर होते हैं? उत्तर: 1000।",
      "प्रश्न: लोकसभा का सामान्य कार्यकाल कितना है? उत्तर: 5 वर्ष।",
      "प्रश्न: 3/4 को प्रतिशत में बदलें। उत्तर: 75 प्रतिशत।",
      "प्रश्न: RAM किस प्रकार की मेमोरी है? उत्तर: अस्थायी (volatile) मेमोरी।",
      "प्रश्न: भारत का राष्ट्रीय पशु कौन है? उत्तर: बाघ।",
      "प्रश्न: भारतीय रिजर्व बैंक की स्थापना किस वर्ष हुई? उत्तर: 1935।",
      "प्रश्न: 144 का वर्गमूल क्या है? उत्तर: 12।",
      "प्रश्न: पृथ्वी का प्राकृतिक उपग्रह कौन है? उत्तर: चंद्रमा।",
      "प्रश्न: भारत में मौलिक अधिकार संविधान के किस भाग में हैं? उत्तर: भाग III।",
      "प्रश्न: 1 घंटे में कितने सेकंड होते हैं? उत्तर: 3600।",
      "प्रश्न: प्रकाश संश्लेषण में पौधे कौन सी गैस लेते हैं? उत्तर: कार्बन डाइऑक्साइड।",
      "प्रश्न: भारत का सर्वोच्च न्यायालय कहाँ है? उत्तर: नई दिल्ली।",
      "प्रश्न: 200 का 15 प्रतिशत कितना है? उत्तर: 30।",
      "प्रश्न: कंप्यूटर में डेटा की सबसे छोटी इकाई क्या है? उत्तर: बिट।",
      "प्रश्न: विश्व पर्यावरण दिवस कब मनाया जाता है? उत्तर: 5 जून।",
      "प्रश्न: रक्त का लाल रंग किसके कारण होता है? उत्तर: हीमोग्लोबिन।",
      "प्रश्न: 2, 4, 8, 16 के बाद अगली संख्या क्या है? उत्तर: 32।",
      "प्रश्न: भारत का राष्ट्रीय गीत कौन सा है? उत्तर: वंदे मातरम्।",
      "प्रश्न: संविधान सभा के अध्यक्ष कौन थे? उत्तर: डॉ. राजेंद्र प्रसाद।",
      "प्रश्न: 1 हेक्टेयर में कितने वर्ग मीटर होते हैं? उत्तर: 10,000।",
      "प्रश्न: ध्वनि किस माध्यम में नहीं चलती? उत्तर: निर्वात।",
      "प्रश्न: भारत की पहली महिला प्रधानमंत्री कौन थीं? उत्तर: इंदिरा गांधी।",
      "प्रश्न: 81 का वर्गमूल क्या है? उत्तर: 9।",
      "प्रश्न: संयुक्त राष्ट्र दिवस कब है? उत्तर: 24 अक्टूबर।",
    ],
    "अंग्रेजी शब्द": [
      "Reliable — भरोसेमंद। Example: She is a reliable friend.",
      "Improve — सुधारना। Example: Practice improves your skills.",
      "Opportunity — अवसर। Example: This is a good opportunity.",
      "Honest — ईमानदार। Example: Be honest in your work.",
      "Journey — यात्रा। Example: The journey was pleasant.",
      "Protect — रक्षा करना। Example: Protect your personal data.",
      "Useful — उपयोगी। Example: This tool is useful.",
      "Patient — धैर्यवान। Example: Be patient while learning.",
      "Achieve — प्राप्त करना। Example: You can achieve your goal.",
      "Careful — सावधान। Example: Be careful on the road.",
      "Borrow — उधार लेना। Example: May I borrow your pen?",
      "Return — लौटाना। Example: Please return the book.",
      "Compare — तुलना करना। Example: Compare the prices.",
      "Repair — मरम्मत करना। Example: He can repair a bicycle.",
      "Prepare — तैयारी करना। Example: Prepare for the exam.",
      "Save — बचाना। Example: Save water every day.",
      "Spend — खर्च करना। Example: Spend wisely.",
      "Receipt — रसीद। Example: Keep the receipt safe.",
      "Schedule — समय-सारणी। Example: Check your schedule.",
      "Confirm — पुष्टि करना। Example: Confirm the booking.",
      "Available — उपलब्ध। Example: Is this room available?",
      "Request — अनुरोध। Example: I sent a request.",
      "Permission — अनुमति। Example: Ask for permission first.",
      "Accurate — सटीक। Example: The information is accurate.",
      "Maintain — बनाए रखना। Example: Maintain a clean record.",
      "Neighbour — पड़ोसी। Example: Our neighbour is helpful.",
      "Emergency — आपातकाल। Example: Call the emergency number.",
      "Document — दस्तावेज़। Example: Carry your documents.",
      "Healthy — स्वस्थ। Example: Eat healthy food.",
      "Respect — सम्मान करना। Example: Respect every person.",
    ],
    "गणित पहेली": [
      "प्रश्न: 7 + 5 × 2 = ?\nउत्तर: 17; पहले गुणा होगा।",
      "प्रश्न: 100 का 25 प्रतिशत कितना है?\nउत्तर: 25।",
      "प्रश्न: 9 का वर्ग कितना है?\nउत्तर: 81।",
      "प्रश्न: 48 ÷ 6 + 3 = ?\nउत्तर: 11।",
      "प्रश्न: श्रृंखला 2, 4, 8, 16, ?\nउत्तर: 32।",
      "प्रश्न: 3 पेन ₹30 के हैं; एक पेन की कीमत?\nउत्तर: ₹10।",
      "प्रश्न: 1/2 + 1/4 = ?\nउत्तर: 3/4।",
      "प्रश्न: 15 का 40 प्रतिशत कितना है?\nउत्तर: 6।",
      "प्रश्न: 5 मीटर लंबाई और 4 मीटर चौड़ाई वाले आयत का क्षेत्रफल?\nउत्तर: 20 वर्ग मीटर।",
      "प्रश्न: 81 का वर्गमूल क्या है?\nउत्तर: 9।",
      "प्रश्न: ₹500 पर 10 प्रतिशत छूट के बाद कीमत?\nउत्तर: ₹450।",
      "प्रश्न: एक दर्जन में 12 वस्तुएँ हैं; ढाई दर्जन में कितनी?\nउत्तर: 30।",
      "प्रश्न: 60 का 1/5 कितना है?\nउत्तर: 12।",
      "प्रश्न: एक बस 3 घंटे में 150 किमी चले तो औसत गति?\nउत्तर: 50 किमी/घंटा।",
      "प्रश्न: 2.5 किलोमीटर में कितने मीटर?\nउत्तर: 2500।",
      "प्रश्न: यदि 4 कॉपी ₹80 की हैं तो 7 कॉपी कितने की?\nउत्तर: ₹140।",
      "प्रश्न: त्रिभुज के कोणों का योग कितना होता है?\nउत्तर: 180 डिग्री।",
      "प्रश्न: ₹1200 का 5 प्रतिशत कितना है?\nउत्तर: ₹60।",
      "प्रश्न: एक संख्या का दोगुना 46 है; संख्या क्या है?\nउत्तर: 23।",
      "प्रश्न: 0.75 को भिन्न में लिखें।\nउत्तर: 3/4।",
      "प्रश्न: एक वर्ग की भुजा 6 सेमी है; परिमाप?\nउत्तर: 24 सेमी।",
      "प्रश्न: एक वर्ग की भुजा 6 सेमी है; क्षेत्रफल?\nउत्तर: 36 वर्ग सेमी।",
      "प्रश्न: 3/5 को प्रतिशत में बदलें।\nउत्तर: 60 प्रतिशत।",
      "प्रश्न: यदि 8 मजदूर काम 6 दिन में करें, समान गति से 4 मजदूर कितने दिन लेंगे?\nउत्तर: 12 दिन।",
      "प्रश्न: एक वस्तु ₹400 में खरीदी और ₹460 में बेची; लाभ?\nउत्तर: ₹60।",
      "प्रश्न: एक ट्रेन 90 किमी/घंटा से 2 घंटे चले; दूरी?\nउत्तर: 180 किमी।",
      "प्रश्न: 144 ÷ 12 = ?\nउत्तर: 12।",
      "प्रश्न: 5, 10, 15, 20 के बाद अगली संख्या?\nउत्तर: 25।",
      "प्रश्न: ₹2000 पर 1 वर्ष का 5 प्रतिशत साधारण ब्याज?\nउत्तर: ₹100।",
      "प्रश्न: एक घड़ी 3:00 बजे है; घंटे और मिनट की सुई का कोण?\nउत्तर: 90 डिग्री।",
    ],
    "स्वास्थ्य सुझाव": [
      "भोजन से पहले और शौचालय के बाद साबुन से हाथ धोएँ।",
      "शाकाहारी भोजन सुझाव: मूंग दाल चीला, दही और मौसमी सब्जी से नाश्ते में प्रोटीन और रेशा जोड़ें।",
      "शाकाहारी भोजन सुझाव: दोपहर की थाली में दाल, साबुत अनाज, हरी सब्जी और सलाद का संतुलित हिस्सा रखें।",
      "मौसमी फल जानकारी: स्थानीय मौसम में उपलब्ध साबुत फल चुनें; जूस की जगह फल खाने से रेशा भी मिलता है।",
      "पोषण जानकारी: दाल, चना, राजमा, सोया और दूध/दही जैसे शाकाहारी स्रोत भोजन में बारी-बारी शामिल करें।",
      "प्राथमिक उपचार जानकारी: मामूली जलने पर प्रभावित जगह को 20 मिनट ठंडे बहते पानी के नीचे रखें; बर्फ या घरेलू लेप न लगाएँ।",
      "तंबाकू और धूम्रपान से दूरी रखें; छोड़ने के लिए स्वास्थ्य सेवा लें।",
      "दवा की खुराक स्वयं न बदलें; डॉक्टर/फार्मासिस्ट के निर्देश मानें।",
      "लंबे समय बैठने पर हर घंटे थोड़ी देर उठकर चलें।",
      "तेज धूप में छाया, टोपी और पर्याप्त पानी का ध्यान रखें।",
      "बच्चों के टीकाकरण का रिकॉर्ड सुरक्षित रखें और निर्धारित खुराक पूरी कराएँ।",
      "खाँसते या छींकते समय रुमाल/कोहनी से मुँह ढकें।",
      "घाव को साफ बहते पानी से धोएँ; गहरा घाव हो तो चिकित्सा सहायता लें।",
      "रक्तचाप की जाँच योग्य स्वास्थ्यकर्मी से कराएँ; रीडिंग और तारीख लिखें।",
      "मधुमेह में भोजन, दवा और जाँच का रिकॉर्ड डॉक्टर के साथ साझा करें।",
      "आँखों में लगातार दर्द या धुंधलापन हो तो नेत्र विशेषज्ञ से मिलें।",
      "दाँत दिन में दो बार फ्लोराइड टूथपेस्ट से साफ करें।",
      "गर्भावस्था में नियमित ANC जाँच और आयरन-फोलिक एसिड के लिए स्वास्थ्य केंद्र जाएँ।",
      "मानसिक तनाव बढ़े तो भरोसेमंद व्यक्ति या प्रशिक्षित स्वास्थ्यकर्मी से बात करें।",
      "तेज बुखार, साँस में कठिनाई या सीने में दर्द पर तुरंत चिकित्सा सहायता लें।",
      "भोजन को सुरक्षित तापमान पर रखें और खराब गंध वाला भोजन न खाएँ।",
      "शारीरिक गतिविधि उम्र और स्वास्थ्य स्थिति के अनुरूप धीरे-धीरे बढ़ाएँ।",
      "बच्चों को उम्र के अनुसार स्क्रीन से विराम और पर्याप्त नींद दें।",
      "कान में नुकीली वस्तु या कॉटन बड गहराई तक न डालें।",
      "दर्द निवारक दवा बार-बार लेने से पहले डॉक्टर/फार्मासिस्ट से सलाह लें।",
      "मच्छर से बचाव के लिए पूरी बाँह के कपड़े और मच्छरदानी उपयोग करें।",
      "रक्तदान से पहले अधिकृत केंद्र की पात्रता जाँच और स्वास्थ्य जाँच पूरी करें।",
      "शराब का सेवन स्वास्थ्य जोखिम बढ़ाता है; वाहन चलाते समय बिल्कुल न पिएँ।",
      "गर्मी में चक्कर, भ्रम या बेहोशी हो तो ठंडी जगह जाएँ और तुरंत मदद लें।",
      "स्वास्थ्य जाँच की रिपोर्ट तारीख सहित सुरक्षित रखें और डॉक्टर को दिखाएँ।",
    ],
    "खेती सुझाव": [
      "मिट्टी की जाँच रिपोर्ट के अनुसार ही खाद और पोषक तत्व की मात्रा तय करें।",
      "बीज खरीदते समय सीलबंद पैकेट, किस्म, बैच और अंकुरण तिथि देखें।",
      "बीज उपचार के लिए कृषि विभाग द्वारा अनुशंसित विधि और मात्रा अपनाएँ।",
      "बुवाई की तारीख फसल, किस्म और क्षेत्रीय कृषि सलाह के अनुसार चुनें।",
      "सिंचाई से पहले खेत की मिट्टी की नमी और फसल अवस्था जाँचें।",
      "खेत में जलभराव रोकने के लिए निकास नालियाँ साफ रखें।",
      "फसल चक्र अपनाने से मिट्टी पर एक ही पोषक तत्व का दबाव कम होता है।",
      "खरपतवार को शुरुआती अवस्था में नियंत्रित करें ताकि फसल से प्रतिस्पर्धा कम हो।",
      "कीट दिखते ही कीट की पहचान करें; बिना पहचान कीटनाशक न छिड़कें।",
      "कीटनाशक का उपयोग केवल लेबल मात्रा, सुरक्षा कपड़े और हवा की दिशा देखकर करें।",
      "छिड़काव के बाद खेत में प्रवेश का सुरक्षित अंतराल लेबल के अनुसार रखें।",
      "कटाई के लिए सही परिपक्वता अवस्था चुनें ताकि दाना और गुणवत्ता सुरक्षित रहे।",
      "कटे अनाज को भंडारण से पहले अच्छी तरह सुखाएँ।",
      "भंडार में नमी और कीट रोकने के लिए साफ, सूखे डिब्बे/गोदाम रखें।",
      "फसल अवशेष जलाने के बजाय स्थानीय कृषि सलाह से प्रबंधन करें।",
      "मधुमक्खियों की सक्रियता में कीटनाशक छिड़काव से बचें।",
      "ड्रिप सिंचाई में फिल्टर और ड्रिपर नियमित साफ करें।",
      "पशु खाद को अच्छी तरह सड़ाकर और अनुशंसित मात्रा में खेत में डालें।",
      "बीज और खाद की खरीद की रसीद तथा बैच नंबर सुरक्षित रखें।",
      "कृषि यंत्र चलाने से पहले गार्ड और सुरक्षा उपकरण जाँचें।",
      "फसल रोग के लक्षणों की तस्वीर और खेत का विवरण कृषि विशेषज्ञ को दिखाएँ।",
      "पानी की उपलब्धता के अनुसार कम पानी वाली फसल/किस्म पर सलाह लें।",
      "खेत की मेड़ मजबूत रखें ताकि वर्षा जल का कटाव कम हो।",
      "पॉलीहाउस/नर्सरी में हवा का आवागमन और तापमान नियमित देखें।",
      "पौध रोपाई से पहले जड़ों को नुकसान से बचाएँ और उचित दूरी रखें।",
      "दलहनी फसल को चक्र में शामिल करने से मिट्टी में नाइट्रोजन प्रबंधन में मदद मिलती है।",
      "कृषि मौसम चेतावनी मिले तो कटाई, छिड़काव और सिंचाई का समय समायोजित करें।",
      "फसल बीमा की अधिसूचित समय-सीमा और क्षेत्र की शर्तें आवेदन से पहले पढ़ें।",
      "मंडी ले जाने से पहले उपज की सफाई, ग्रेडिंग और तौल रिकॉर्ड रखें।",
      "स्थानीय कृषि विज्ञान केंद्र की प्रशिक्षण बैठक में फसल-विशिष्ट सलाह लें।",
    ],
    "बचत सुझाव": [
      "महीने की शुरुआत में जरूरी खर्च, बचत और वैकल्पिक खर्च अलग लिखें।",
      "बिजली बिल कम करने के लिए खाली कमरे की लाइट और पंखा बंद करें।",
      "पानी बचत के लिए टपकते नल तुरंत ठीक कराएँ और उपयोग के बाद नल बंद रखें।",
      "खरीदारी सूची बनाने से पहले घर में उपलब्ध सामान गिनें और केवल कमी वाली वस्तु खरीदें।",
      "साप्ताहिक भोजन योजना से अनावश्यक किराना खरीद घटाएँ।",
      "बड़े खर्च के लिए पहले से छोटी नियमित राशि अलग रखें।",
      "उधार लेने से पहले कुल ब्याज, किस्त और देर शुल्क लिखकर तुलना करें।",
      "क्रेडिट कार्ड बिल की देय तिथि कैलेंडर में दर्ज करें।",
      "बैंक स्टेटमेंट में अनजान लेन-देन दिखे तो तुरंत बैंक को सूचित करें।",
      "UPI PIN केवल भुगतान अधिकृत करने के लिए डालें; पैसा पाने के लिए PIN न डालें।",
      "ATM से नकदी निकालते समय PIN ढकें और रसीद सुरक्षित रखें।",
      "बीमा पॉलिसी खरीदने से पहले कवरेज, अपवाद और प्रीमियम पढ़ें।",
      "बैंक जमा पर ब्याज दर के साथ लॉक-इन और समयपूर्व निकासी शर्तें देखें।",
      "ईंधन बचत के लिए टायर में निर्माता द्वारा बताया सही दबाव रखें और अनावश्यक इंजन आइडलिंग रोकें।",
      "दैनिक नकद खर्च लिखने से महीने के अंत में रिसाव पहचानना आसान होता है।",
      "ऑनलाइन खरीद में अंतिम कीमत, डिलीवरी शुल्क और वापसी नियम देखें।",
      "अनावश्यक खर्च रोकने के लिए हर खरीद से पहले पूछें कि यह अभी जरूरी है या टाली जा सकती है।",
      "बच्चों की फीस और किताबों के लिए अलग मासिक बजट रखें।",
      "घर के रखरखाव के लिए सालाना अनुमानित खर्च अलग रखें।",
      "आपात निधि को रोजमर्रा के खर्च से अलग खाते में रखें।",
      "किसी निवेश में निश्चित ऊँचे मुनाफे के वादे पर भरोसा न करें।",
      "लोन ऐप से पहले RBI विनियमित बैंक/NBFC की पहचान जाँचें।",
      "किस्त चूकने पर छिपने के बजाय ऋणदाता से लिखित पुनर्भुगतान विकल्प पूछें।",
      "घर के बिजली, पानी और गैस बिल की देय तारीख कैलेंडर में लिखें; देर शुल्क से बचें।",
      "बाजार में कीमत तुलना करते समय मात्रा और गुणवत्ता भी बराबर रखें।",
      "मौसमी सब्जियाँ खरीदने से भोजन लागत और भंडारण दोनों में मदद मिल सकती है।",
      "परिवार के साझा खर्च का हिसाब सबकी सहमति से रखें।",
      "डिजिटल रसीद और वारंटी कार्ड एक फोल्डर में रखें।",
      "बचत लक्ष्य को तारीख और राशि के साथ लिखें; प्रगति मासिक देखें।",
      "किसी को OTP, CVV, UPI PIN या नेटबैंकिंग पासवर्ड बताना बचत नहीं, जोखिम है।",
    ],
    "बच्चे की पढ़ाई": [
      "कक्षा के बाद उसी दिन 15 मिनट में पढ़े हुए पाठ का पुनरावलोकन करें।",
      "होमवर्क शुरू करने से पहले किताब, कॉपी और पेंसिल एक जगह रखें।",
      "लंबे अध्याय को छोटे भागों में बाँटकर हर भाग के बाद दोहराएँ।",
      "बच्चे से उत्तर रटवाने के बजाय अपने शब्दों में समझाने को कहें।",
      "गणित में गलती होने पर केवल उत्तर नहीं, हर चरण जाँचें।",
      "पढ़ते समय कठिन शब्दों का अर्थ शब्दकोश में खोजकर लिखें।",
      "हर सप्ताह पुरानी गलतियों की कॉपी दोबारा हल करें।",
      "परीक्षा से एक रात पहले नया पाठ शुरू करने के बजाय पुनरावृत्ति करें।",
      "स्कूल की समय-सारणी और छुट्टियों को घर के कैलेंडर में लिखें।",
      "पढ़ाई के दौरान फोन को दूर रखकर ध्यान भटकने से बचाएँ।",
      "कहानी पढ़ने के बाद बच्चे से पात्र और घटना का सार पूछें।",
      "टेबल, चार्ट और चित्र से विज्ञान के कठिन विचार समझाएँ।",
      "गुणा पहाड़े रोज थोड़े समय बोलकर और लिखकर अभ्यास करें।",
      "अंग्रेजी के नए शब्द का अर्थ, उच्चारण और एक वाक्य साथ लिखें।",
      "हिंदी लेखन में विराम चिह्न और वर्तनी की अलग जाँच करें।",
      "बच्चे को प्रश्न पूछने का समय दें; तुरंत उत्तर बताने की जल्दी न करें।",
      "परीक्षा की तैयारी में छोटे लक्ष्य और बीच में विश्राम रखें।",
      "स्कूल बैग रात को समय-सारणी के अनुसार तैयार करें।",
      "बच्चे की तुलना दूसरे बच्चों से न करें; उसकी पिछली प्रगति देखें।",
      "पढ़ाई की जगह पर रोशनी और बैठने की ऊँचाई ठीक रखें।",
      "ऑनलाइन कक्षा के बाद आँखों और शरीर को स्क्रीन से विराम दें।",
      "बच्चे को पुस्तकालय से उम्रानुसार पुस्तक चुनने दें।",
      "प्रोजेक्ट में बच्चे को खुद लिखने और बनाने दें; पूरा काम अभिभावक न करें।",
      "परीक्षा के दिन प्रवेश पत्र, पेन और समय पहले जाँचें।",
      "नियमित नींद और नाश्ता सीखने की क्षमता में मदद करते हैं।",
      "बच्चे की उपलब्धि पर प्रयास की प्रशंसा करें, केवल अंक की नहीं।",
      "कठिन विषय के लिए शिक्षक से विशिष्ट प्रश्न पूछकर सहायता लें।",
      "स्कूल अनुपस्थिति पर छूटा पाठ और गृहकार्य उसी सप्ताह पूरा करें।",
      "गणित के सवाल रोजमर्रा की खरीदारी और माप से जोड़कर समझाएँ।",
      "पढ़ाई का साप्ताहिक समय बच्चे के साथ मिलकर तय करें।",
    ],
    "महिला सुझाव": [
      "अपने पहचान और बैंक दस्तावेज़ों की प्रतियाँ सुरक्षित स्थान पर रखें।",
      "बैंक खाते और मोबाइल नंबर पर नियंत्रण अपने पास रखें; PIN साझा न करें।",
      "स्वयं सहायता समूह की बैठक में बचत और ऋण का लिखित रिकॉर्ड माँगें।",
      "छोटा व्यवसाय शुरू करने से पहले लागत, बिक्री मूल्य और मासिक खर्च लिखें।",
      "सिलाई/खाद्य उत्पाद जैसे काम में गुणवत्ता और स्वच्छता मानक तय करें।",
      "ऑनलाइन काम के नाम पर पहले पैसे माँगने वाले प्रस्ताव की जाँच करें।",
      "कार्यस्थल पर उत्पीड़न की शिकायत के लिए संस्थान की आंतरिक समिति की जानकारी रखें।",
      "आपात स्थिति में 112 और राज्य महिला हेल्पलाइन की जानकारी फोन में सुरक्षित रखें।",
      "गर्भावस्था में पंजीकरण और नियमित जाँच के लिए नजदीकी स्वास्थ्य केंद्र जाएँ।",
      "मातृ वंदना योजना की पात्रता और दस्तावेज आंगनवाड़ी/स्वास्थ्य केंद्र से समझें।",
      "बेटी की शिक्षा के लिए स्कूल प्रवेश, छात्रवृत्ति और बैंक रिकॉर्ड समय पर रखें।",
      "महिला उद्यम के लिए Udyam पंजीकरण की सरकारी प्रक्रिया निःशुल्क है।",
      "कार्य और घर की जिम्मेदारियों के लिए परिवार में स्पष्ट समय-विभाजन करें।",
      "महत्वपूर्ण चिकित्सा रिपोर्ट तारीख सहित फाइल में रखें।",
      "सुरक्षित यात्रा के लिए वाहन नंबर और यात्रा विवरण भरोसेमंद व्यक्ति से साझा करें।",
      "किसी अनजान व्यक्ति को निजी फोटो, OTP या पहचान दस्तावेज न भेजें।",
      "घर से काम के प्रस्ताव में लिखित काम, भुगतान और कंपनी विवरण जाँचें।",
      "बचत खाते में नामांकन (nominee) विवरण सही और अद्यतन रखें।",
      "स्वरोजगार ऋण लेने से पहले ब्याज, किस्त और कुल भुगतान समझें।",
      "कौशल प्रशिक्षण चुनते समय प्रमाणपत्र की मान्यता और प्लेसमेंट दावे जाँचें।",
      "महिला स्वयं सहायता समूह के खाते में दो अधिकृत हस्ताक्षरकर्ता नियम समझें।",
      "घरेलू हिंसा या तत्काल खतरे में सुरक्षित स्थान और स्थानीय सहायता सेवा तक पहुँच बनाएँ।",
      "मासिक धर्म स्वच्छता सामग्री साफ और सूखी जगह रखें; उपयोग के बाद सुरक्षित निपटान करें।",
      "स्वास्थ्य समस्या पर शर्म या दबाव के कारण जाँच टालें नहीं।",
      "काम की मजदूरी और भुगतान तारीख लिखित रूप में तय करें।",
      "बच्चों की देखभाल के साथ अपने आराम और स्वास्थ्य का समय भी रखें।",
      "डिजिटल भुगतान की रसीद और ग्राहक का ऑर्डर रिकॉर्ड सुरक्षित रखें।",
      "बैंक या सरकारी कार्यालय में आवेदन की रसीद और शिकायत नंबर लें।",
      "घर की संपत्ति/किरायेदारी कागज में अपना नाम और अधिकार समझें।",
      "आर्थिक निर्णय में दस्तावेज पढ़े बिना खाली कागज पर हस्ताक्षर न करें।",
    ],
    "बुजुर्ग सुझाव": [
      "दवाओं की सूची में नाम, खुराक और समय लिखकर डॉक्टर को दिखाएँ।",
      "दवा के डिब्बे पर तारीख और समय का लेबल लगाएँ।",
      "फर्श से ढीली चटाई और तार हटाएँ ताकि गिरने का जोखिम घटे।",
      "रात में बिस्तर से शौचालय तक हल्की रोशनी रखें।",
      "चश्मा और सुनने का यंत्र नियमित जाँच के लिए ले जाएँ।",
      "डॉक्टर की अपॉइंटमेंट और रिपोर्ट परिवार कैलेंडर में दर्ज करें।",
      "पेंशन खाते में नाम और बैंक विवरण सही रखें।",
      "जीवन प्रमाणपत्र जमा करने की तारीख पहले से नोट करें।",
      "अजनबी कॉल पर पेंशन रोकने की धमकी से डरकर OTP न बताएँ।",
      "बैंक में नामांकन और संपर्क मोबाइल की जानकारी अद्यतन रखें।",
      "चलने में अस्थिरता हो तो सहायक छड़ी की सही ऊँचाई विशेषज्ञ से तय करें।",
      "भोजन में पर्याप्त प्रोटीन और विविधता के लिए स्वास्थ्यकर्मी से सलाह लें।",
      "प्यास कम लगे तब भी दिन भर उचित मात्रा में पानी लें, यदि डॉक्टर ने रोक न लगाई हो।",
      "नियमित हल्की गतिविधि उम्र और स्वास्थ्य के अनुसार करें।",
      "दाँत/डेंचर की सफाई और मुँह की जाँच नियमित रखें।",
      "सुनने में कठिनाई हो तो टीवी की आवाज बढ़ाने के बजाय कान की जाँच कराएँ।",
      "घर में बाथरूम के पास पकड़ने वाली रेलिंग लगवाने पर विचार करें।",
      "चक्कर या बेहोशी की घटना की तारीख और परिस्थिति डॉक्टर को बताएँ।",
      "आपात संपर्क नंबर फोन और कागज दोनों पर रखें।",
      "आधार, पेंशन और बैंक कागज की मूल प्रति किसी अनजान एजेंट को न दें।",
      "सर्दी में कमरे को गर्म रखें लेकिन बंद कमरे में अंगीठी न जलाएँ।",
      "धूप में निकलते समय पानी, टोपी और आवश्यक दवा साथ रखें।",
      "परिवार के साथ सप्ताह में एक बार स्वास्थ्य और जरूरतों पर बात करें।",
      "टीकाकरण और नियमित जाँच की सलाह डॉक्टर से उम्र के अनुसार लें।",
      "किसी योजना में नाम जुड़ने से पहले आधिकारिक स्वीकृति पत्र देखें।",
      "घर में फोन चार्ज रखें और जरूरी नंबर स्पीड डायल में जोड़ें।",
      "खाने में नमक या चीनी कम करने से पहले चिकित्सक की व्यक्तिगत सलाह लें।",
      "दृष्टि कमजोर हो तो दवा के लेबल बड़े अक्षरों में लिखवाएँ।",
      "दवा की खुराक छूट जाए तो दोगुनी खुराक स्वयं न लें; निर्देश पूछें।",
      "बुजुर्ग पेंशन योजना की आयु और आय सीमा राज्य के अनुसार जाँचकर ही आवेदन करें।",
    ],
    "दुकान सुझाव": [
      "दैनिक बिक्री, नकद और डिजिटल भुगतान अलग-अलग दर्ज करें।",
      "हर खरीद की रसीद लेकर स्टॉक रजिस्टर में मात्रा लिखें।",
      "पहले समाप्ति तिथि वाला सामान पहले बेचने की व्यवस्था रखें।",
      "ग्राहक को कीमत और मात्रा खरीद से पहले स्पष्ट बताएँ।",
      "दुकान खुलने और बंद होने का समय बाहर साफ लिखें।",
      "उधार देते समय ग्राहक, रकम और वापसी तारीख लिखें।",
      "खराब या एक्सपायरी सामान को बिक्री स्टॉक से तुरंत अलग करें।",
      "डिजिटल भुगतान की पुष्टि अपने बैंक ऐप में करें, केवल स्क्रीनशॉट पर भरोसा न करें।",
      "दुकान के QR कोड पर अपना नाम और बैंक विवरण मिलाकर देखें।",
      "ग्राहक की शिकायत का समय और समाधान लिखित रूप में दर्ज करें।",
      "दुकान में अग्निशामक यंत्र की वैधता और पहुँच जाँचें।",
      "खाद्य दुकान में हाथ धोने और सतह साफ करने का निश्चित समय रखें।",
      "दुकान के बिजली तार और एक्सटेंशन बोर्ड पर ओवरलोड न करें।",
      "महीने के अंत में धीमे बिकने वाले स्टॉक की सूची बनाएँ।",
      "माल मँगाने से पहले उपलब्ध स्टॉक और औसत बिक्री देखें।",
      "मूल्य टैग और बिल में एक ही कीमत रखें।",
      "ग्राहक का फोन नंबर उसकी सहमति से ही प्रचार संदेश के लिए रखें।",
      "ऑनलाइन ऑर्डर में डिलीवरी शुल्क और समय पहले बताएँ।",
      "कामगार की ड्यूटी और भुगतान का स्पष्ट रिकॉर्ड रखें।",
      "व्यवसाय लाइसेंस और कर की देय तारीख कैलेंडर में दर्ज करें।",
      "दुकान की सफाई, कचरा और नाली रोज बंद करने से पहले जाँचें।",
      "ग्राहक के लौटाए सामान के लिए लिखित रिटर्न नीति प्रदर्शित करें।",
      "मौसमी मांग से पहले ही सीमित मात्रा में स्टॉक परीक्षण करें।",
      "दुकान में नकदी रखने की सीमा तय करें और नियमित बैंक जमा करें।",
      "आपूर्तिकर्ता से गुणवत्ता, मात्रा और भुगतान शर्तें लिखित में लें।",
      "नकली नोट की आशंका पर नोट को आगे न चलाएँ; बैंक की सलाह लें।",
      "दुकान का इंटरनेट/फोन बंद हो तो वैकल्पिक भुगतान व्यवस्था स्पष्ट रखें।",
      "ग्राहक को बिल देना बिक्री का प्रमाण और हिसाब दोनों है।",
      "मुनाफा निकालने से पहले किराया, वेतन और माल लागत घटाएँ।",
      "हर सप्ताह बिक्री और खर्च का छोटा सारांश बनाकर निर्णय लें।",
    ],
    "यात्रा सुझाव": [
      "यात्रा से पहले टिकट, पहचान पत्र और होटल पुष्टि एक जगह रखें।",
      "ट्रेन/बस का समय केवल आधिकारिक ऑपरेटर ऐप या स्टेशन सूचना से जाँचें।",
      "यात्रा के दिन मौसम चेतावनी देखकर कपड़े और समय तय करें।",
      "दवा लेने वाले यात्री अपनी दवा और पर्ची मूल पैकिंग में रखें।",
      "बुजुर्ग यात्री के लिए सीट, चढ़ने में सहायता और विश्राम का समय रखें।",
      "बच्चों के साथ यात्रा में अभिभावक का फोन नंबर उनके पास लिखकर रखें।",
      "अनजान व्यक्ति के भेजे टिकट लिंक पर भुगतान न करें।",
      "होटल बुकिंग में पता, रद्दीकरण नीति और कुल शुल्क पढ़ें।",
      "वाहन किराये पर लेने से पहले ईंधन, किलोमीटर और बीमा शर्त लिखित लें।",
      "लंबी सड़क यात्रा में चालक को नियमित विश्राम दें।",
      "पहाड़ी सड़क पर रात में अनावश्यक यात्रा से बचें और मौसम चेतावनी मानें।",
      "तीर्थ यात्रा में स्थानीय मंदिर/प्रशासन के दर्शन नियम पहले पढ़ें।",
      "हरिद्वार घाट पर तेज धारा और चेतावनी चिह्नों का पालन करें।",
      "नदी में स्नान के समय गहरे पानी और बैरिकेड पार न करें।",
      "यात्रा बजट में भोजन, स्थानीय परिवहन और आकस्मिक खर्च अलग रखें।",
      "महत्वपूर्ण दस्तावेज की डिजिटल प्रति सुरक्षित रखें, पर मूल भी साथ रखें।",
      "सामान पर नाम और फोन नंबर का टैग लगाएँ; सार्वजनिक रूप से पूरा पता न लिखें।",
      "भीड़ में बच्चों और बुजुर्गों को अकेला न छोड़ें।",
      "रेलवे प्लेटफॉर्म पर चलती ट्रेन में चढ़ने/उतरने की कोशिश न करें।",
      "बस में सामान चालक/परिचालक की बताई सुरक्षित जगह पर रखें।",
      "यात्रा बीमा खरीदने से पहले कवरेज और अपवाद पढ़ें।",
      "स्थानीय टैक्सी का किराया और वाहन नंबर यात्रा शुरू होने से पहले नोट करें।",
      "ईंधन स्टेशन पर वाहन से उतरते समय बच्चों को सुरक्षित रखें।",
      "पहाड़ी/दूरस्थ यात्रा में फोन चार्ज और ऑफलाइन नक्शा तैयार रखें।",
      "आपात स्थिति में स्थानीय प्रशासन/112 से सहायता लें।",
      "धार्मिक स्थल पर पोशाक, फोटोग्राफी और प्रवेश नियमों का सम्मान करें।",
      "यात्रा के दौरान कचरा निर्धारित डिब्बे में डालें; प्राकृतिक स्थल साफ रखें।",
      "समूह यात्रा में मिलने का स्थान और समय पहले तय करें।",
      "विदेश यात्रा में पासपोर्ट वैधता और वीजा नियम पहले जाँचें।",
      "यात्रा के बाद टिकट और खर्च की रसीदें सुरक्षित रखें।",
    ],
  };
  int _idx(DateTime d,int n)=>DateTime(d.year,d.month,d.day).difference(DateTime(2020,1,1)).inDays % n;
  Map<String,String> _daily(DateTime d) {
    final result = <String,String>{};
    for (final entry in _dailyContentGroups().entries) {
      final value = entry.key == 'व्रत-त्यौहार'
          ? _festivalFor(d, entry.key)
          : entry.value[_idx(d, entry.value.length)];
      if (value.isNotEmpty) result[entry.key] = value;
    }
    return result;
  }

  Map<String,List<String>> _dailyContentGroups() => _contentSeeds;
  String dailyContentFor(DailyServiceItem item, DateTime date) {
    final group = item.contentGroup;
    if (group.isEmpty) return '';
    if (group == 'व्रत-त्यौहार') {
      if (item.id == 'कैलेंडर-त्यौहार-01') return '${item.name}\n${_panchang(date)['तिथि']}';
      if (item.id == 'कैलेंडर-त्यौहार-02') { final p = _panchang(date); return '${item.name}\n${p['तिथि']}\n${p['हिंदी महीना']}'; }
      if (item.id == 'कैलेंडर-त्यौहार-03') return '${item.name}\n${_panchang(date)['हिंदी महीना']}';
      return _festivalFor(date, item.name);
    }
    final content = _dailyContentGroups()[group];
    if (content == null || content.isEmpty) return '';
    final relevant = content.where((entry) => _contentMatchesTopic(item, entry)).toList();
    final pool = relevant.isNotEmpty ? relevant : content;
    return '${item.name}\n${pool[_idx(date, pool.length)]}';
  }

  bool _contentMatchesTopic(DailyServiceItem item, String entry) {
    final n = item.name;
    if (item.contentGroup == 'सरकारी कागज') {
      if (n.contains('वोटर') && entry.contains('मतदाता सूची')) return true;
      if (n.contains('लाइसेंस') && entry.contains('दुकान लाइसेंस')) return true;
      const keys = <String>['आधार','PAN','पैन','मतदाता','राशन','आयुष्मान','ई-श्रम','श्रमिक','ड्राइविंग','वाहन','RC','पासपोर्ट','बैंक','पेंशन','किसान','भूमि','बिजली','पानी','दुकान','GST','उद्यम','जन्म','मृत्यु','विवाह','जाति','निवास','आय प्रमाण'];
      for (final key in keys) {
        if (n.contains(key) && entry.toLowerCase().contains(key.toLowerCase())) return true;
      }
      return n == 'आवेदन दस्तावेज' && entry.isNotEmpty;
    }
    if (item.contentGroup == 'सरकारी योजना') {
      if (n == 'नई सरकारी योजना') return false;
      if (n == 'योजना पात्रता') return true;
      if (n.contains('आयुष्मान') && entry.contains('आयुष्मान')) return true;
      if (n.contains('मातृत्व') && entry.contains('मातृ वंदना')) return true;
      if (n.contains('बेटी शिक्षा') && entry.contains('सुकन्या')) return true;
      if (n.contains('वरिष्ठ नागरिक योजना') && entry.contains('वय वंदना')) return true;
      if (n.contains('पेंशन जानकारी') && entry.contains('वृद्धावस्था पेंशन')) return true;
      if (n.contains('छात्रवृत्ति') && entry.contains('छात्रवृत्ति')) return true;
      if (n.contains('किसान योजना') && (entry.contains('किसान क्रेडिट कार्ड') || entry.contains('PM-KISAN'))) return true;
      const keys = <String>['ई-श्रम','PM-KISAN','आयुष्मान','उज्ज्वला','जन-धन','अटल पेंशन','PM-SYM','आवास','सुकन्या','मातृ वंदना','वृद्धावस्था','छात्रवृत्ति','Vishwakarma','किसान क्रेडिट','खाद्य सुरक्षा','स्वनिधि','मुद्रा','Stand-Up','PMEGP','ग्रामीण आजीविका','PM पोषण','वय वंदना'];
      for (final key in keys) {
        if (n.toLowerCase().contains(key.toLowerCase()) && entry.toLowerCase().contains(key.toLowerCase())) return true;
      }
      return false;
    }
    if (item.contentGroup == 'स्वास्थ्य सुझाव') {
      if (n.contains('शाकाहारी')) return entry.contains('शाकाहारी भोजन सुझाव');
      if (n.contains('मौसमी फल')) return entry.contains('मौसमी फल जानकारी');
      if (n.contains('पोषण')) return entry.contains('पोषण जानकारी');
      if (n.contains('प्राथमिक')) return entry.contains('प्राथमिक उपचार जानकारी');
    }
    if (item.contentGroup == 'बचत सुझाव') {
      if (n.contains('दैनिक खर्च')) return entry.contains('दैनिक नकद खर्च');
      if (n.contains('मासिक बजट') || n.contains('परिवार बजट')) return entry.contains('महीने की शुरुआत') || entry.contains('बजट');
      if (n.contains('बिजली')) return entry.contains('बिजली');
      if (n.contains('पानी')) return entry.contains('पानी बचत');
      if (n.contains('रसोई')) return entry.contains('भोजन योजना');
      if (n.contains('बचत लक्ष्य')) return entry.contains('बचत लक्ष्य');
      if (n.contains('खरीदारी')) return entry.contains('खरीदारी सूची');
      if (n.contains('अनावश्यक खर्च')) return entry.contains('अनावश्यक खर्च');
      if (n.contains('ईंधन')) return entry.contains('ईंधन बचत');
      if (n.contains('बिल')) return entry.contains('बिल की देय तारीख');
      return false;
    }
    return true;
  }

  String _festivalFor(DateTime date, String topic) {
    // Dates are based on the 2027 New Delhi Hindu calendar; local tithi observance can vary.
    final candidates = <DateTime,String>{
      DateTime(2027,1,3): 'सफला एकादशी — 3 जनवरी 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,1,5): 'भौम प्रदोष और मासिक शिवरात्रि — 5 जनवरी 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,1,7): 'मार्गशीर्ष/पौष अमावस्या — 7 जनवरी 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,1,9): 'चंद्र दर्शन — 9 जनवरी 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,1,11): 'विनायक चतुर्थी — 11 जनवरी 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,1,13): 'स्कंद षष्ठी — 13 जनवरी 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,1,14): 'लोहड़ी — 14 जनवरी 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,1,15): 'मकर संक्रांति और पोंगल — 15 जनवरी 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,1,16): 'मासिक दुर्गाष्टमी — 16 जनवरी 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,1,18): 'पौष पुत्रदा एकादशी — 18 जनवरी 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,1,20): 'बुध प्रदोष व्रत — 20 जनवरी 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,1,22): 'पौष पूर्णिमा — 22 जनवरी 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,1,25): 'सकट चौथ — 25 जनवरी 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,1,26): 'गणतंत्र दिवस — 26 जनवरी 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,1,29): 'कालाष्टमी — 29 जनवरी 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,2,2): 'षटतिला एकादशी — 2 फरवरी 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,2,6): 'मौनी अमावस्या — 6 फरवरी 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,2,11): 'वसंत पंचमी — 11 फरवरी 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,2,13): 'रथ सप्तमी और कुंभ संक्रांति — 13 फरवरी 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,2,17): 'जया एकादशी — 17 फरवरी 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,2,20): 'माघ पूर्णिमा — 20 फरवरी 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,3,4): 'विजया एकादशी — 4 मार्च 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,3,6): 'महाशिवरात्रि — 6 मार्च 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,3,8): 'सोमवती अमावस्या — 8 मार्च 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,3,18): 'आमलकी एकादशी — 18 मार्च 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,3,21): 'होलिका दहन — 21 मार्च 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,3,22): 'होली — 22 मार्च 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,3,30): 'शीतला अष्टमी/बसोड़ा — 30 मार्च 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,4,2): 'पापमोचनी एकादशी — 2 अप्रैल 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,4,7): 'चैत्र नवरात्रि, उगादी और गुड़ी पड़वा — 7 अप्रैल 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,4,9): 'गणगौर — 9 अप्रैल 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,4,12): 'यमुना छठ — 12 अप्रैल 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,4,14): 'मेष संक्रांति — 14 अप्रैल 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,4,15): 'राम नवमी — 15 अप्रैल 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,4,17): 'कामदा एकादशी — 17 अप्रैल 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,4,20): 'हनुमान जयंती और चैत्र पूर्णिमा — 20 अप्रैल 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,5,2): 'वरुथिनी एकादशी — 2 मई 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,5,8): 'परशुराम जयंती — 8 मई 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,5,9): 'अक्षय तृतीया — 9 मई 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,5,12): 'गंगा सप्तमी — 12 मई 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,5,14): 'सीता नवमी — 14 मई 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,5,16): 'मोहिनी एकादशी — 16 मई 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,5,18): 'नृसिंह जयंती — 18 मई 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,5,20): 'बुद्ध पूर्णिमा — 20 मई 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,6,1): 'अपरा एकादशी — 1 जून 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,6,4): 'वट सावित्री व्रत और शनि जयंती — 4 जून 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,6,13): 'गंगा दशहरा — 13 जून 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,6,14): 'निर्जला एकादशी — 14 जून 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,6,18): 'वट पूर्णिमा — 18 जून 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,6,30): 'योगिनी एकादशी — 30 जून 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,7,5): 'जगन्नाथ रथयात्रा — 5 जुलाई 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,7,14): 'देवशयनी एकादशी — 14 जुलाई 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,7,18): 'गुरु पूर्णिमा — 18 जुलाई 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,7,29): 'कामिका एकादशी — 29 जुलाई 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,8,2): 'सोमवती अमावस्या — 2 अगस्त 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,8,4): 'हरियाली तीज — 4 अगस्त 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,8,6): 'नाग पंचमी — 6 अगस्त 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,8,12): 'श्रावण पुत्रदा एकादशी — 12 अगस्त 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,8,13): 'वरलक्ष्मी व्रत — 13 अगस्त 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,8,17): 'रक्षाबंधन — 17 अगस्त 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,8,20): 'कजरी तीज — 20 अगस्त 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,8,25): 'श्रीकृष्ण जन्माष्टमी — 25 अगस्त 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,8,28): 'अजा एकादशी — 28 अगस्त 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,9,3): 'हरतालिका तीज — 3 सितंबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,9,4): 'गणेश चतुर्थी और ऋषि पंचमी — 4 सितंबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,9,8): 'राधाष्टमी — 8 सितंबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,9,11): 'पार्श्व एकादशी — 11 सितंबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,9,12): 'ओणम — 12 सितंबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,9,14): 'अनंत चतुर्दशी और गणेश विसर्जन — 14 सितंबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,9,16): 'पितृपक्ष आरंभ — 16 सितंबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,9,17): 'विश्वकर्मा पूजा — 17 सितंबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,9,26): 'इंदिरा एकादशी — 26 सितंबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,9,29): 'सर्वपितृ अमावस्या — 29 सितंबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,9,30): 'शारदीय नवरात्रि आरंभ — 30 सितंबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,10,7): 'दुर्गाष्टमी और सरस्वती पूजा — 7 अक्टूबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,10,8): 'महानवमी — 8 अक्टूबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,10,9): 'विजयादशमी/दशहरा — 9 अक्टूबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,10,11): 'पापांकुशा एकादशी — 11 अक्टूबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,10,14): 'शरद पूर्णिमा — 14 अक्टूबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,10,18): 'करवा चौथ — 18 अक्टूबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,10,22): 'अहोई अष्टमी — 22 अक्टूबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,10,25): 'रमा एकादशी — 25 अक्टूबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,10,27): 'धनतेरस — 27 अक्टूबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,10,28): 'नरक चतुर्दशी — 28 अक्टूबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,10,29): 'दीपावली और लक्ष्मी पूजा — 29 अक्टूबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,10,30): 'गोवर्धन पूजा — 30 अक्टूबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,10,31): 'भाई दूज — 31 अक्टूबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,11,4): 'छठ पूजा — 4 नवंबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,11,10): 'देवउठनी एकादशी — 10 नवंबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,11,11): 'तुलसी विवाह — 11 नवंबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,11,14): 'कार्तिक पूर्णिमा — 14 नवंबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,11,20): 'कालभैरव जयंती — 20 नवंबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,11,24): 'उत्पन्ना एकादशी — 24 नवंबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,12,3): 'विवाह पंचमी — 3 दिसंबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,12,9): 'गीता जयंती और मोक्षदा एकादशी — 9 दिसंबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,12,13): 'दत्तात्रेय जयंती और मार्गशीर्ष पूर्णिमा — 13 दिसंबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,12,16): 'धनु संक्रांति — 16 दिसंबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,12,23): 'सफला एकादशी — 23 दिसंबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
      DateTime(2027,12,27): 'सोमवती अमावस्या — 27 दिसंबर 2027। तिथि/पूजा समय हरिद्वार के स्थानीय पंचांग से अंतिम रूप में मिलाएँ।',
    };

    final today = DateTime(date.year,date.month,date.day);
    final upcoming = candidates.entries.where((e) => !e.key.isBefore(today)).toList()..sort((a,b)=>a.key.compareTo(b.key));
    if (upcoming.isEmpty) return '';
    final next = upcoming.first;
    final days = next.key.difference(today).inDays;
    return '${topic}\nअगला निकटवर्ती पर्व: ${days == 0 ? 'आज' : '$days दिन बाद'} — ${next.value}';
  }

  // A topic is live in the app when tapping it shows today's date-indexed content.
  int get liveTopicCount => dailyServiceCatalogue.where((item) => !item.hasExternalLiveData && item.hasDailyContent).length;
  int get externalLiveTopicCount => dailyServiceCatalogue.where((item) => item.hasExternalLiveData).length;
  int get remainingDailyContentTopics => dailyServiceCatalogue.length - liveTopicCount - externalLiveTopicCount;
  Future<Map<String,String>> loadSolarTimes() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw StateError('स्थान सेवा बंद है।');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      throw StateError('सूर्योदय-सूर्यास्त के लिए स्थान अनुमति आवश्यक है।');
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 12)),
    );
    final now = DateTime.now();
    final sunrise = _solarTime(now, position.latitude, position.longitude, true);
    final sunset = _solarTime(now, position.latitude, position.longitude, false);
    return {'सूर्योदय': _clock(sunrise), 'सूर्यास्त': _clock(sunset)};
  }
  String _clock(DateTime date) => '${date.hour.toString().padLeft(2,'0')}:${date.minute.toString().padLeft(2,'0')}';
  DateTime _solarTime(DateTime date, double latitude, double longitude, bool sunrise) {
    final n = date.difference(DateTime(date.year,1,1)).inDays + 1;
    final lngHour = longitude / 15.0;
    final t = n + ((sunrise ? 6.0 : 18.0) - lngHour) / 24.0;
    final m = 0.9856 * t - 3.289;
    final rad = math.pi / 180.0;
    final l = (m + 1.916 * math.sin(m * rad) + 0.020 * math.sin(2 * m * rad) + 282.634) % 360.0;
    var ra = math.atan(0.91764 * math.tan(l * rad)) / rad;
    ra = (ra + 360.0) % 360.0;
    final lQuadrant = (l / 90.0).floor() * 90.0;
    final raQuadrant = (ra / 90.0).floor() * 90.0;
    ra = (ra + lQuadrant - raQuadrant) / 15.0;
    final sinDec = 0.39782 * math.sin(l * rad);
    final cosDec = math.cos(math.asin(sinDec));
    final cosH = (math.cos(90.833 * rad) - sinDec * math.sin(latitude * rad)) /
        (cosDec * math.cos(latitude * rad));
    if (cosH < -1.0 || cosH > 1.0) throw StateError('इस तारीख और स्थान पर सूर्योदय/सूर्यास्त की गणना उपलब्ध नहीं है।');
    final h = (sunrise ? 360.0 - math.acos(cosH) / rad : math.acos(cosH) / rad) / 15.0;
    final localMeanTime = h + ra - 0.06571 * t - 6.622;
    final timezoneHours = DateTime.now().timeZoneOffset.inMinutes / 60.0;
    final localHours = (localMeanTime - lngHour + timezoneHours + 24.0) % 24.0;
    final midnight = DateTime(date.year,date.month,date.day);
    return midnight.add(Duration(seconds: (localHours * 3600).round()));
  }

  double _normalizeDegrees(double value) => (value % 360 + 360) % 360;

  ({double moon, double sun}) _eclipticLongitudes(DateTime date) =>
      eclipticSunMoonLongitudes(date);

  double _elongationDegrees(DateTime date) {
    final positions = _eclipticLongitudes(date);
    return _normalizeDegrees(positions.moon - positions.sun);
  }

  DateTime _previousNewMoon(DateTime date) {
    var newer = date.toUtc();
    var newerAngle = _elongationDegrees(newer);
    var older = newer;
    var olderAngle = newerAngle;
    var found = false;
    for (var day = 1; day <= 35; day++) {
      older = date.toUtc().subtract(Duration(days: day));
      olderAngle = _elongationDegrees(older);
      if (olderAngle > 300.0 && newerAngle < 60.0) {
        found = true;
        break;
      }
      newer = older;
      newerAngle = olderAngle;
    }
    if (!found) throw StateError('Previous astronomical new moon was not found.');
    var low = older;
    var high = newer;
    for (var i = 0; i < 42; i++) {
      final midMicros = (low.microsecondsSinceEpoch + high.microsecondsSinceEpoch) ~/ 2;
      final mid = DateTime.fromMicrosecondsSinceEpoch(midMicros, isUtc: true);
      if (_elongationDegrees(mid) > 180.0) {
        low = mid;
      } else {
        high = mid;
      }
    }
    return DateTime.fromMicrosecondsSinceEpoch(
      (low.microsecondsSinceEpoch + high.microsecondsSinceEpoch) ~/ 2,
      isUtc: true,
    );
  }

  Map<String,String> _panchang(DateTime d) {
    final now = d.toUtc();
    final elongation = _elongationDegrees(now);
    final tithiNumber = ((elongation / 12.0).floor().clamp(0, 29) + 1).toInt();
    const tithis = ['प्रतिपदा','द्वितीया','तृतीया','चतुर्थी','पंचमी','षष्ठी','सप्तमी','अष्टमी','नवमी','दशमी','एकादशी','द्वादशी','त्रयोदशी','चतुर्दशी','पूर्णिमा'];
    final paksha = tithiNumber <= 15 ? 'शुक्ल पक्ष' : 'कृष्ण पक्ष';
    final tithiName = tithis[(tithiNumber - 1) % 15];
    final newMoon = _previousNewMoon(now);
    final newMoonSun = _eclipticLongitudes(newMoon).sun;
    final yearDecimal = newMoon.year + (newMoon.month - 1) / 12.0;
    final lahiriAyanamsa = 23.853055 + (50.290966 / 3600.0) * (yearDecimal - 2000.0);
    final siderealSun = _normalizeDegrees(newMoonSun - lahiriAyanamsa);
    final solarSign = (siderealSun / 30.0).floor() % 12;
    const amantaMonths = ['वैशाख','ज्येष्ठ','आषाढ़','श्रावण','भाद्रपद','आश्विन','कार्तिक','मार्गशीर्ष','पौष','माघ','फाल्गुन','चैत्र'];
    final amanta = amantaMonths[solarSign];
    final purnimanta = amantaMonths[(solarSign + (tithiNumber > 15 ? 1 : 0)) % 12];
    return {
      'तिथि': '$paksha $tithiName',
      'हिंदी महीना': '$purnimanta (पूर्णिमांत) / $amanta (अमान्त)',
    };
  }
  Future<Map<String,String>> loadHomeCards() async {
    final now=DateTime.now(), result=<String,String>{};
    result.addAll(_panchang(now)); result.addAll(_daily(now));
    try {
      final response=await http.get(Uri.parse(_weatherUri)).timeout(const Duration(seconds:8));
      if(response.statusCode==200){
        final json=jsonDecode(response.body) as Map<String,dynamic>, current=json['current'] as Map<String,dynamic>;
        final temp=current['temperature_2m'], humidity=current['relative_humidity_2m'], rain=current['precipitation'];
        if(temp is num && humidity is num) { final wind=current['wind_speed_10m']; result['मौसम']='हरिद्वार: '+temp.round().toString()+'°C • नमी '+humidity.round().toString()+'% • हवा '+(wind is num ? wind.round().toString() : '—')+' km/h • वर्षा '+(rain is num?rain:0).toString()+' mm'; result['तापमान']='हरिद्वार तापमान: '+temp.round().toString()+'°C'; result['आर्द्रता']='हरिद्वार आर्द्रता: '+humidity.round().toString()+'%'; if(wind is num) result['हवा']='हरिद्वार हवा: '+wind.round().toString()+' km/h'; }
        await IntelligentDiaryService.instance.record(action:'Daily Update weather refresh',how:'Open-Meteo free forecast API over HTTPS; Haridwar coordinates',why:'मौसम कार्ड अपडेट',result:result['मौसम']??'मौसम डेटा अधूरा',status:result.containsKey('मौसम')?'success':'partial',workDone:result.containsKey('मौसम')?1:0,workRemaining:result.containsKey('मौसम')?0:1,actor:'Daily Update Engine',safeDetails:{'source':'Open-Meteo','license':'CC BY 4.0; attribution in Settings'});
      }
    } catch (_) { /* Hide unavailable weather; never invent data. */ }
    try {
      final response=await http.get(Uri.parse('https://api.frankfurter.dev/v2/rate/USD/INR')).timeout(const Duration(seconds:8));
      if(response.statusCode==200){
        final json=jsonDecode(response.body) as Map<String,dynamic>;
        final rate=json['rate'], rateDate=json['date'];
        if(rate is num && rateDate is String && rate > 0){
          result['डॉलर-रुपया']='1 USD = ₹'+rate.toStringAsFixed(2)+' • '+rateDate+' • संदर्भ दर';
          await IntelligentDiaryService.instance.record(action:'Daily Update USD INR refresh',how:'Frankfurter free public reference-rate API over HTTPS; no API key',why:'डॉलर-रुपया कार्ड अपडेट',result:result['डॉलर-रुपया']!,status:'success',workDone:1,workRemaining:0,actor:'Daily Update Engine',safeDetails:{'source':'Frankfurter','base':'USD','quote':'INR','date':rateDate});
        }
      }
    } catch (_) { /* Hide unavailable exchange rate; never invent a rate. */ }
    return result;
  }
  String _hindiMonth(int month)=>const ['','पौष / माघ','माघ / फाल्गुन','फाल्गुन / चैत्र','चैत्र / वैशाख','वैशाख / ज्येष्ठ','ज्येष्ठ / आषाढ़','आषाढ़ / सावन','सावन / भादों','भादों / क्वार','क्वार / कार्तिक','कार्तिक / अगहन','अगहन / पौष'][month];
}
class DailyUpdateHomePanel extends StatefulWidget {
  const DailyUpdateHomePanel({super.key});
  @override State<DailyUpdateHomePanel> createState()=>_DailyUpdateHomePanelState();
}
class _DailyUpdateHomePanelState extends State<DailyUpdateHomePanel>{
  late Future<Map<String,String>> _future;
  @override void initState(){super.initState();_future=DailyUpdateEngine.instance.loadHomeCards();}
  @override Widget build(BuildContext context)=>FutureBuilder<Map<String,String>>(future:_future,builder:(context,snapshot){
    final hi = Localizations.localeOf(context).languageCode != 'en';
    final data=snapshot.data??const <String,String>{};
    const keys=<String>['तिथि','हिंदी महीना','मौसम','डॉलर-रुपया','सुविचार','कहानी','पहेली','श्लोक','चौपाई','सरकारी कागज'];
    final labels = {for (final key in keys) key: (hi ? key : key)};
    final visible=keys;
    if(visible.isEmpty)return const SizedBox.shrink();
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[Expanded(child:Text(hi?'आज की जानकारी':'Today at a glance',style:const TextStyle(fontSize:18,fontWeight:FontWeight.w900))),IconButton(tooltip:hi?'फिर से अपडेट करें':'Refresh',onPressed:()=>setState(()=>_future=DailyUpdateEngine.instance.loadHomeCards()),icon:const Icon(Icons.refresh))]),
      GridView.builder(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,childAspectRatio:2.8,crossAxisSpacing:8,mainAxisSpacing:8),itemCount:visible.length,itemBuilder:(context,index){final key=visible[index];final value=data[key] ?? (hi?'अभी लाइव डेटा उपलब्ध नहीं':'Live data unavailable');return Container(padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:Theme.of(context).colorScheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(12)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.center,children:[Text(labels[key]!,style:const TextStyle(fontSize:11,fontWeight:FontWeight.w800)),Text(value,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:12))]));}),
      Align(alignment:Alignment.centerRight,child:TextButton.icon(onPressed:()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>const DailyCategoriesScreen())),icon:const Icon(Icons.grid_view),label:Text(hi?'सभी सेवाएँ देखें':'Browse all categories')))
    ]);
  });
}

class DailyServiceContentScreen extends StatefulWidget {
  const DailyServiceContentScreen({super.key, required this.item});
  final DailyServiceItem item;
  @override State<DailyServiceContentScreen> createState() => _DailyServiceContentScreenState();
}

class _DailyServiceContentScreenState extends State<DailyServiceContentScreen> {
  late Future<Map<String,String>> _live;
  @override void initState() { super.initState(); _live = DailyUpdateEngine.instance.loadHomeCards(); }

  String _liveKey() {
    if (widget.item.id == 'भाव-पैसा-06') return 'डॉलर-रुपया';
    if (widget.item.id == 'मौसम-खेती-03') return 'तापमान';
    if (widget.item.id == 'मौसम-खेती-04') return 'हवा';
    if (widget.item.id == 'मौसम-खेती-05') return 'आर्द्रता';
    return 'मौसम';
  }

  @override Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    final now = DateTime.now();
    final engine = DailyUpdateEngine.instance;
    final group = widget.item.hasExternalLiveData ? (hi ? 'लाइव डेटा' : 'Live data') : widget.item.contentGroup;
    return Scaffold(
      appBar: AppBar(title: Text(widget.item.name)),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.doc('dailyTopicSettings/${widget.item.id}').snapshots(),
        builder: (context, topicSnapshot) {
          final custom = (topicSnapshot.data?.data()?['content'] ?? '').toString().trim();
          final content = custom.isNotEmpty ? custom : engine.dailyContentFor(widget.item, now);
          return ListView(padding: const EdgeInsets.all(16), children: [
            Text(widget.item.name, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(group, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Text('${now.day.toString().padLeft(2,'0')}-${now.month.toString().padLeft(2,'0')}-${now.year}', style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 12),
            if (content.isNotEmpty) Card(child: Padding(padding: const EdgeInsets.all(16), child: Text(content, style: Theme.of(context).textTheme.bodyLarge))),
            if (widget.item.hasExternalLiveData)
              FutureBuilder<Map<String,String>>(
                future: _live,
                builder: (context, snapshot) {
                  final value = snapshot.data?[_liveKey()];
                  if (value == null) return const SizedBox.shrink();
                  return Card(child: ListTile(leading: const Icon(Icons.wifi), title: Text(hi ? 'सत्यापित लाइव डेटा' : 'Verified live data'), subtitle: Text(value)));
                },
              ),
          ]);
        },
      ),
    );
  }
}

class DailyCategoriesScreen extends StatefulWidget {
  const DailyCategoriesScreen({super.key});
  @override State<DailyCategoriesScreen> createState() => _DailyCategoriesScreenState();
}

class _DailyCategoriesScreenState extends State<DailyCategoriesScreen> {
  final controller = TextEditingController();
  String query = '';
  late Future<Map<String,String>> _availability;
  @override void initState() { super.initState(); _availability = DailyUpdateEngine.instance.loadHomeCards(); }
  @override void dispose() { controller.dispose(); super.dispose(); }

  bool _liveAvailable(DailyServiceItem item, Map<String,String> data) {
    if (!item.hasExternalLiveData) return true;
    final key = item.id == 'भाव-पैसा-06' ? 'डॉलर-रुपया' : item.id == 'मौसम-खेती-03' ? 'तापमान' : item.id == 'मौसम-खेती-04' ? 'हवा' : item.id == 'मौसम-खेती-05' ? 'आर्द्रता' : 'मौसम';
    return data.containsKey(key);
  }

  @override Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return Scaffold(
      appBar: AppBar(
        title: Text(hi ? 'उपलब्ध दैनिक सेवाएँ' : 'Available daily topics'),
        actions: [IconButton(
          tooltip: hi ? 'स्रोत और लाइसेंस' : 'Sources & licences',
          icon: const Icon(Icons.info_outline),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DailyUpdateSourcesScreen())),
        )],
      ),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(12), child: TextField(
          controller: controller, onChanged: (v) => setState(() => query = v),
          decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: hi ? 'सेवा या कैटेगरी खोजें' : 'Search service or category', border: const OutlineInputBorder()),
        )),
        Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('dailyTopicSettings').snapshots(),
          builder: (context, settingsSnapshot) {
            final overrides = {
              for (final doc in settingsSnapshot.data?.docs ?? const <QueryDocumentSnapshot<Map<String, dynamic>>>[])
                doc.id: doc.data(),
            };
            return FutureBuilder<Map<String,String>>(
              future: _availability,
              builder: (context, snapshot) {
                if (!snapshot.hasData && snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                final data = snapshot.data ?? const <String,String>{};
                final filtered = dailyServiceCatalogue.where((item) {
                  final override = overrides[item.id] ?? const <String, dynamic>{};
                  final custom = (override['content'] ?? '').toString().trim();
                  return override['enabled'] != false
                    && (custom.isNotEmpty || item.hasDailyContent)
                    && _liveAvailable(item, data)
                    && ('${item.category} ${item.name} ${item.id}').toLowerCase().contains(query.toLowerCase());
                }).toList();
                return Column(children: [
                  Padding(padding: const EdgeInsets.symmetric(horizontal:12,vertical:4), child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(hi ? '${filtered.length} विषय उपलब्ध' : '${filtered.length} topics available'),
                  )),
                  Expanded(child: filtered.isEmpty
                    ? Center(child: Text(hi ? 'अभी कोई सत्यापित सामग्री उपलब्ध नहीं है।' : 'No verified content is available right now.'))
                    : ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (context,index) {
                          final item = filtered[index];
                          return ListTile(
                            title: Text(item.name), subtitle: Text(item.category),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => DailyServiceContentScreen(item:item))),
                          );
                        },
                      )),
                ]);
              },
            );
          },
        )),
      ]),
    );
  }
}
