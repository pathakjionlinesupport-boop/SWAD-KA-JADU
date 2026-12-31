import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:geolocator/geolocator.dart';
import 'meeus_ephemeris.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../services/intelligent_diary_service.dart';

const List<String> dailyContentGroupNames = [
  'सुविचार', 'कहानी', 'पहेली', 'श्लोक', 'चौपाई', 'सरकारी कागज',
  'घरेलू सुझाव', 'व्रत-त्यौहार', 'सरकारी योजना', 'नौकरी सवाल',
  'अंग्रेजी शब्द', 'गणित पहेली', 'स्वास्थ्य सुझाव', 'खेती सुझाव',
  'बचत सुझाव', 'बच्चे की पढ़ाई', 'महिला सुझाव', 'बुजुर्ग सुझाव',
  'दुकान सुझाव', 'यात्रा सुझाव',
];

class DailyServiceItem {
  const DailyServiceItem({required this.id,required this.category,required this.name});
  final String id,category,name;
  String get contentGroup => dailyContentGroupFor(this);
  bool get hasDailyContent => dailyContentGroupNames.contains(contentGroup);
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
  final c = item.category, n = item.name;
  if (c == 'कैलेंडर-त्यौहार') return 'व्रत-त्यौहार';
  if (c == 'मौसम-खेती' || c == 'खेती-बाड़ी') return 'खेती सुझाव';
  if (c == 'भाव-पैसा' || c == 'घर खर्च-बचत') return 'बचत सुझाव';
  if (c == 'सरकारी स्कीम-ID') {
    return (n.contains('आधार') || n.contains('पैन') || n.contains('मतदाता') || n.contains('राशन') || n.contains('ID') || n.contains('दस्तावेज')) ? 'सरकारी कागज' : 'सरकारी योजना';
  }
  if (c == 'नौकरी-परीक्षा') return 'नौकरी सवाल';
  if (c == 'यात्रा-स्थानीय' || c == 'यात्रा-वाहन') return 'यात्रा सुझाव';
  if (c == 'खाना-सेहत-घर') return (n.contains('स्वस्थ') || n.contains('पोषण') || n.contains('प्राथमिक') || n.contains('सेहत')) ? 'स्वास्थ्य सुझाव' : 'घरेलू सुझाव';
  if (c == 'कस्टमर संबंध' || c == 'मेरा काम अपने आप' || c == 'दुकान-व्यापार' || c == 'काम-धंधा') return 'दुकान सुझाव';
  if (c == 'मैचिंग-सुरक्षा' || c == 'शादी-परिवार') return 'महिला सुझाव';
  if (c == 'बच्चे-पढ़ाई' || c == 'पढ़ाई-करियर') return (n.contains('गणित')) ? 'गणित पहेली' : (n.contains('अंग्रेजी') || n.contains('भाषा')) ? 'अंग्रेजी शब्द' : 'बच्चे की पढ़ाई';
  if (c == 'महिला-परिवार') return 'महिला सुझाव';
  if (c == 'बुजुर्ग-सेहत') return 'बुजुर्ग सुझाव';
  if (c == 'गाँव-शहर') return (n.contains('खेती') || n.contains('किसान')) ? 'खेती सुझाव' : 'घरेलू सुझाव';
  if (c == 'धर्म-संस्कृति') return (n.contains('श्लोक')) ? 'श्लोक' : (n.contains('चौपाई') || n.contains('रामायण')) ? 'चौपाई' : 'व्रत-त्यौहार';
  if (c == 'खेल-मनोरंजन') return (n.contains('पहेली') || n.contains('प्रश्न')) ? 'पहेली' : 'स्वास्थ्य सुझाव';
  if (c == 'मोबाइल-तकनीक' || c == 'सुरक्षा-आपातकाल' || c == 'सुरक्षा-पैसा-ऐप') return 'बचत सुझाव';
  if (c == 'रोजमर्रा-घर') return 'घरेलू सुझाव';
  if (c == 'सेहत') return 'स्वास्थ्य सुझाव';
  if (c == 'सरकारी कागज') return 'सरकारी कागज';
  if (c == 'मनोरंजन-समाज') return (n.contains('श्लोक')) ? 'श्लोक' : (n.contains('चौपाई')) ? 'चौपाई' : (n.contains('पहेली')) ? 'पहेली' : (n.contains('सुविचार')) ? 'सुविचार' : 'कहानी';
  return 'घरेलू सुझाव';
}

class DailyUpdateEngine {
  DailyUpdateEngine._();
  static final instance=DailyUpdateEngine._();
  static const _weatherUri='https://api.open-meteo.com/v1/forecast?latitude=29.9457&longitude=78.1642&current=temperature_2m,relative_humidity_2m,precipitation,weather_code,wind_speed_10m&timezone=Asia%2FKolkata';
  static const _thoughts=['निरंतर प्रयास सफलता की राह है।','अच्छे शब्द सबसे बड़ी पूँजी हैं।','आज का छोटा कदम कल बड़ा परिणाम देगा।','सेवा और सत्य जीवन को सुंदर बनाते हैं।','समय का सम्मान अवसर पहचानता है।'];
  static const _stories=['किसान रोज थोड़ा बीज बोता और देखभाल करता रहा; खेत लहलहा उठा। सीख: धैर्य फल देता है।','बच्ची ने सूखे पौधे को रोज पानी दिया; नई पत्तियाँ आ गईं। सीख: छोटी मदद बड़ा बदलाव लाती है।','दो पड़ोसियों ने मिलकर रास्ता ठीक किया। सीख: सहयोग से काम आसान होता है।'];
  static const _riddles=['जितना बाँटें उतना बढ़ता है? उत्तर: ज्ञान।','दाँत हैं पर खाता नहीं? उत्तर: कंघी।','पानी पीते ही मर जाती है? उत्तर: आग।','आपकी है, दूसरे अधिक लेते हैं? उत्तर: आपका नाम।'];
  static const _shlokas=['कर्मण्येवाधिकारस्ते मा फलेषु कदाचन। — भगवद्गीता 2.47','विद्या ददाति विनयं, विनयाद् याति पात्रताम्।','सर्वे भवन्तु सुखिनः, सर्वे सन्तु निरामयाः।'];
  static const _chaupais=['परहित सरिस धरम नहि भाई। पर पीड़ा सम नहि अधमाई।','धीरज धरम मित्र अरु नारी। आपद काल परखिए चारी।','करम प्रधान विश्व करि राखा। जो जस करइ सो तस फल चाखा।'];
  static const _govDocs=[
    'आधार में नाम/जन्मतिथि सुधार के लिए Aadhaar Seva Kendra जाएँ; मूल पहचान प्रमाण साथ रखें और रसीद का URN सुरक्षित रखें।',
    'राशन कार्ड में सदस्य जोड़ने के लिए राज्य खाद्य विभाग/ई-PDS या स्थानीय राशन कार्यालय में परिवार विवरण, पहचान और संबंध प्रमाण दें।',
    'आयुष्मान कार्ड के लिए पहले लाभार्थी सूची में परिवार का नाम खोजें; पात्र मिलने पर Aadhaar और राशन/परिवार पहचान से अस्पताल के Ayushman Mitra या CSC पर e-KYC कराएँ।',
    'PAN में नाम, जन्मतिथि या पता सुधार के लिए Protean या UTIITSL के अधिकृत आवेदन माध्यम से अनुरोध करें; पहचान और जन्मतिथि प्रमाण मेल खाने चाहिए।',
    'मतदाता सूची में नाम/पता सुधारने के लिए Form 8 Voters’ Service Portal, Voter Helpline App या BLO के माध्यम से जमा करें; पता प्रमाण रखें।',
    'नया मतदाता पंजीकरण 18 वर्ष की पात्र आयु पर Form 6 से करें; फोटो, आयु प्रमाण और निवास प्रमाण लगाएँ।',
    'आय प्रमाणपत्र के लिए राज्य e-District/तहसील में पहचान, निवास और आय के समर्थन दस्तावेज़ दें; सत्यापन के बाद सक्षम अधिकारी जारी करता है।',
    'जन्म प्रमाणपत्र जन्म-स्थान के नगर निकाय/ग्राम पंचायत के Registrar of Births and Deaths से लें; अस्पताल रिकॉर्ड और माता-पिता की पहचान तैयार रखें।',
    'ड्राइविंग लाइसेंस में पता बदलने के लिए Parivahan Sarathi पर राज्य चुनें; DL नंबर, पहचान और नए पते का प्रमाण दें।',
    'ई-श्रम प्रोफाइल सुधारने के लिए UAN और Aadhaar-लिंक मोबाइल के साथ आधिकारिक e-Shram सेवा या CSC जाएँ; OTP किसी एजेंट को न बताएँ।',
  ];
  static const _homeTips=['कच्चे और पके भोजन के बर्तन अलग रखें; हाथ साबुन से धोएँ।','पीने का पानी ढके बर्तन में रखें और टंकी नियमित साफ करें।','गीले फर्श पर सावधानी रखें ताकि फिसलने का खतरा कम हो।','खराब गंध वाला या खराब भोजन उपयोग न करें।','गीले हाथों से बिजली के उपकरण न छुएँ; खराब तार के लिए इलेक्ट्रीशियन बुलाएँ।'];
  static const _dailyFestivalInfo=[
    'व्रत-त्योहार: व्रत का निर्णय स्थानीय सूर्योदय पंचांग से करें; यह सामान्य स्मरण है, आज के व्रत की पुष्टि नहीं।',
    'एकादशी व्रत: तिथि और पारण समय अपने शहर के प्रमाणित पंचांग से जाँचें।',
    'पूर्णिमा व्रत: स्थानीय सूर्योदय और चंद्रोदय के अनुसार नियम बदल सकते हैं।',
    'अमावस्या: तर्पण/अनुष्ठान की परंपरा परिवार और क्षेत्र के अनुसार जाँचें।',
    'प्रदोष व्रत: प्रदोष काल स्थानीय सूर्यास्त से तय होता है; समय सत्यापित करें।',
    'संकष्टी चतुर्थी: चंद्रोदय और चतुर्थी तिथि स्थानीय पंचांग से मिलाएँ।',
    'नवरात्रि: घटस्थापना मुहूर्त और तिथि स्थानीय पंचांग से सत्यापित करें।',
    'शिवरात्रि: निशीथ काल और चतुर्दशी तिथि का समय शहर के अनुसार देखें।',
    'करवा चौथ: चंद्रोदय और व्रत-समापन का स्थानीय समय जाँचें।',
    'त्योहार की तारीखें परंपरा और स्थान से बदल सकती हैं; स्थानीय पंचांग की पुष्टि करें।'
  ];
  static const _dailySchemes=[
    'PM-KISAN: पात्र भूमि-धारक किसान परिवार को ₹6,000 सालाना तीन ₹2,000 किस्तों में मिलते हैं; संस्थागत भूमि-धारक और तय उच्च-आय/पद श्रेणियाँ अपात्र हैं।',
    'PM-KISAN आवेदन: Aadhaar, बैंक खाता, मोबाइल और भूमि रिकॉर्ड तैयार रखें; pmkisan.gov.in के New Farmer Registration या CSC/राजस्व अधिकारी से आवेदन करें।',
    'PM-KISAN में eKYC अनिवार्य है; पोर्टल/ऐप पर OTP से या अधिकृत CSC पर बायोमेट्रिक eKYC पूरा करें।',
    'आयुष्मान भारत PM-JAY: सूचीबद्ध पात्र परिवार को सूचीबद्ध अस्पतालों में प्रति परिवार प्रति वर्ष ₹5 लाख तक कैशलेस अस्पताल उपचार मिलता है।',
    'PM-JAY पात्रता SECC/सरकारी लाभार्थी सूची और राज्य की स्वीकृत विस्तारित सूची से तय होती है; यह सभी नागरिकों के लिए स्वतः उपलब्ध योजना नहीं है।',
    'PM-JAY कार्ड के लिए पहले परिवार की पात्रता खोजें; Aadhaar और राशन कार्ड/परिवार पहचान लेकर सूचीबद्ध अस्पताल के Ayushman Mitra या CSC पर e-KYC कराएँ।',
    'ई-श्रम पंजीकरण सामान्यतः 16–59 वर्ष के असंगठित कामगारों के लिए है; EPFO/ESIC सदस्य या सरकारी वित्त-पोषित NPS सदस्य पात्र नहीं होते।',
    'ई-श्रम के लिए Aadhaar-लिंक मोबाइल, Aadhaar और बैंक विवरण से eshram.gov.in या CSC पर पंजीकरण करें; पंजीकरण अपने-आप नकद लाभ की गारंटी नहीं है।',
    'प्रधानमंत्री उज्ज्वला योजना में वयस्क महिला ऐसे गरीब परिवार से आवेदन करती है जिसके घर LPG कनेक्शन न हो; Aadhaar, बैंक विवरण, राशन/परिवार दस्तावेज़ LPG वितरक को दें।',
    'अटल पेंशन योजना में प्रवेश आयु 18–40 वर्ष है; बैंक/डाकघर बचत खाता और ऑटो-डेबिट चाहिए; चुनी गई पेंशन राशि के अनुसार नियमित अंशदान होता है।',
  ];
  static const _jobQuestions=[
    'प्रश्न: भारत का संविधान कब लागू हुआ? उत्तर: 26 जनवरी 1950।',
    'प्रश्न: 15 का 20% कितना है? उत्तर: 3।',
    'प्रश्न: CPU का पूरा नाम क्या है? उत्तर: Central Processing Unit।',
    'प्रश्न: भारत की राजधानी क्या है? उत्तर: नई दिल्ली।',
    'प्रश्न: 12 × 8 कितना है? उत्तर: 96।',
    'प्रश्न: जल का रासायनिक सूत्र क्या है? उत्तर: H₂O।',
    'प्रश्न: 1 किलोमीटर में कितने मीटर? उत्तर: 1000।',
    'प्रश्न: लोकसभा का सामान्य कार्यकाल कितने वर्ष? उत्तर: 5 वर्ष।',
    'प्रश्न: 3/4 को प्रतिशत में लिखें। उत्तर: 75%।',
    'प्रश्न: RAM किस प्रकार की मेमोरी है? उत्तर: अस्थायी (volatile) मेमोरी।'
  ];
  static const _englishWords=[
    'English word: Reliable — भरोसेमंद। Example: She is reliable.',
    'English word: Improve — सुधारना। Example: Practice can improve your skills.',
    'English word: Opportunity — अवसर। Example: This is a good opportunity.',
    'English word: Honest — ईमानदार। Example: Be honest in your work.',
    'English word: Journey — यात्रा। Example: The journey was pleasant.',
    'English word: Protect — रक्षा करना। Example: Protect your personal data.',
    'English word: Useful — उपयोगी। Example: This book is useful.',
    'English word: Patient — धैर्यवान। Example: Be patient while learning.',
    'English word: Achieve — प्राप्त करना। Example: You can achieve your goal.',
    'English word: Careful — सावधान। Example: Be careful on the road.'
  ];
  static const _mathPuzzles=[
    'गणित पहेली: 7 + 5 × 2 = ? उत्तर: 17 (पहले गुणा)।',
    'गणित पहेली: 100 का 25% कितना? उत्तर: 25।',
    'गणित पहेली: 9² कितना? उत्तर: 81।',
    'गणित पहेली: 48 ÷ 6 + 3 = ? उत्तर: 11।',
    'गणित पहेली: अगली संख्या 2, 4, 8, 16, ? उत्तर: 32।',
    'गणित पहेली: 3 पेन ₹30 के हैं; 1 पेन? उत्तर: ₹10।',
    'गणित पहेली: 1/2 + 1/4 = ? उत्तर: 3/4।',
    'गणित पहेली: 15 का 40% कितना? उत्तर: 6।',
    'गणित पहेली: आयत 5 × 4 का क्षेत्रफल? उत्तर: 20 वर्ग इकाई।',
    'गणित पहेली: 81 का वर्गमूल? उत्तर: 9।'
  ];
  static const _healthDailyTips=[
    'स्वास्थ्य सुझाव: प्यास और मौसम के अनुसार पर्याप्त सुरक्षित पानी पिएँ।',
    'स्वास्थ्य सुझाव: भोजन से पहले और शौचालय के बाद साबुन से हाथ धोएँ।',
    'स्वास्थ्य सुझाव: रोज अपनी क्षमता के अनुसार कुछ समय चलें-फिरें।',
    'स्वास्थ्य सुझाव: नियमित सोने-जागने का समय बनाए रखने की कोशिश करें।',
    'स्वास्थ्य सुझाव: भोजन में विविध फल, सब्जियाँ और दालें शामिल करें।',
    'स्वास्थ्य सुझाव: दवा केवल निर्धारित निर्देश के अनुसार लें; स्वयं बदलाव न करें।',
    'स्वास्थ्य सुझाव: लंबे समय तक बैठने पर बीच-बीच में उठकर चलें।',
    'स्वास्थ्य सुझाव: तेज धूप में छाया लें और मौसम के अनुसार सावधानी रखें।',
    'स्वास्थ्य सुझाव: तनाव हो तो विराम लें और भरोसेमंद व्यक्ति से बात करें।',
    'स्वास्थ्य सुझाव: लगातार या गंभीर लक्षण हों तो योग्य स्वास्थ्यकर्मी से सलाह लें।'
  ];

  int _idx(DateTime d,int n)=>DateTime(d.year,d.month,d.day).difference(DateTime(2020,1,1)).inDays % n;
  Map<String,String> _daily(DateTime d) => {for (final entry in _dailyContentGroups(d).entries) entry.key: entry.key == 'व्रत-त्यौहार' ? _festivalFor(d, entry.key) : entry.value[_idx(d,entry.value.length)]};

  static const Map<String,List<String>> _contentSeeds = {
 'सुविचार': _thoughts,
 'कहानी': _stories,
 'पहेली': _riddles,
 'श्लोक': _shlokas,
 'चौपाई': _chaupais,
 'सरकारी कागज': _govDocs,
 'घरेलू सुझाव': _homeTips,
 'व्रत-त्यौहार': _dailyFestivalInfo,
 'सरकारी योजना': _dailySchemes,
 'नौकरी सवाल': _jobQuestions,
 'अंग्रेजी शब्द': _englishWords,
 'गणित पहेली': _mathPuzzles,
 'स्वास्थ्य सुझाव': _healthDailyTips,
    'खेती सुझाव': ["बुवाई से पहले स्थानीय कृषि विज्ञान केंद्र से फसल और किस्म की सलाह लें।","सिंचाई से पहले मिट्टी की नमी और मौसम पूर्वानुमान जाँचें।","बीज को सूखी, ठंडी और सुरक्षित जगह पर रखें।","खेत में पानी जमा न होने दें; निकासी व्यवस्था देखें।"],
    'बचत सुझाव': ["खर्च लिखें और जरूरत तथा इच्छा में अंतर करें।","हर खरीद से पहले दो दुकानों के भाव और गुणवत्ता की तुलना करें।","आपात जरूरत के लिए छोटी नियमित बचत अलग रखें।","OTP, UPI PIN और बैंक पासवर्ड किसी से साझा न करें।"],
    'बच्चे की पढ़ाई': ["बच्चे के लिए रोज एक निश्चित, शांत पढ़ाई समय रखें।","लंबे पाठ को छोटे हिस्सों में बाँटकर दोहराएँ।","गलत उत्तर पर डाँटने के बजाय तरीका समझने में मदद करें।","पढ़ाई के बीच छोटे विराम और पर्याप्त नींद रखें।"],
    'महिला सुझाव': ["जरूरी दस्तावेज़ों की सुरक्षित प्रतियाँ अलग रखें।","किसी योजना में आवेदन से पहले पात्रता और आधिकारिक शुल्क जाँचें।","ऑनलाइन सहायता लेते समय OTP या PIN साझा न करें।","आय और खर्च का सरल मासिक लेखा रखें।"],
    'बुजुर्ग सुझाव': ["दवाओं की सूची और डॉक्टर के निर्देश एक जगह लिखकर रखें।","घर में रास्ते रोशन और फिसलन-मुक्त रखें।","नियमित जाँच का समय परिवार के साथ तय करें।","आपातकालीन संपर्क फोन और कागज दोनों पर रखें।"],
    'दुकान सुझाव': ["दैनिक बिक्री और खर्च का हिसाब उसी दिन लिखें।","ग्राहक को कीमत, मात्रा और डिलीवरी समय स्पष्ट बताएँ।","स्टॉक में पहले आया सामान पहले उपयोग करने की व्यवस्था रखें।","ग्राहक की शिकायत सुनकर समाधान और समय स्पष्ट करें।"],
    'यात्रा सुझाव': ["यात्रा से पहले टिकट, पहचान पत्र और जरूरी फोन चार्ज जाँचें।","मौसम और सड़क की स्थिति देखकर यात्रा योजना बनाएँ।","बुजुर्गों के लिए दवा और आपात संपर्क साथ रखें।","अनजान लिंक से टिकट या होटल भुगतान न करें।"],
  };
  Map<String,List<String>> _dailyContentGroups(DateTime date) => _contentSeeds;
  String dailyContentFor(DailyServiceItem item, DateTime date) {
    final group = item.contentGroup;
    if (group == 'व्रत-त्यौहार') return _festivalFor(date, item.name);
    final content = _dailyContentGroups(date)[group];
    if (content == null || content.isEmpty) return 'आज इस विषय की सामग्री उपलब्ध नहीं है।';
    final detail = content[_idx(date, content.length)];
    return '${item.name}: ${_topicSpecificLead(item)}\\n$detail';
  }
  String _topicSpecificLead(DailyServiceItem item) {
    final n = item.name;
    if (n.contains('बचत') || n.contains('खर्च') || n.contains('बजट')) return 'इस विषय में आज का काम: खर्च, बचत और भुगतान का यह खास पहलू समझें।';
    if (n.contains('बैंक') || n.contains('UPI') || n.contains('भुगतान')) return 'इस विषय में आज का काम: लेन-देन की सुरक्षा और सही रिकॉर्ड पर ध्यान दें।';
    if (n.contains('किसान') || n.contains('खेती') || n.contains('फसल') || n.contains('बीज')) return 'इस विषय में आज का काम: खेत, फसल और मौसम से जुड़ा यह व्यावहारिक कदम अपनाएँ।';
    if (n.contains('योजना') || n.contains('पात्रता')) return 'इस विषय में आज का काम: पात्रता, लाभ और आवेदन की प्रक्रिया समझें।';
    if (n.contains('आधार') || n.contains('पैन') || n.contains('राशन') || n.contains('मतदाता') || n.contains('दस्तावेज़')) return 'इस विषय में आज का काम: जरूरी प्रमाण और आवेदन प्रक्रिया सही रखें।';
    if (n.contains('पढ़ाई') || n.contains('परीक्षा') || n.contains('गणित') || n.contains('अंग्रेजी')) return 'इस विषय में आज का अभ्यास और उसका हल नीचे दिया है।';
    if (n.contains('स्वास्थ्य') || n.contains('सेहत') || n.contains('दवा')) return 'इस विषय में आज की सावधानी और उपयोगी जानकारी पढ़ें।';
    if (n.contains('यात्रा') || n.contains('रेल') || n.contains('बस') || n.contains('तीर्थ')) return 'इस यात्रा विषय के लिए आज की तैयारी और सुरक्षा जानकारी।';
    return 'इस विषय के लिए आज की उपयोगी, विषय-संबंधित जानकारी।';
  }
  String _festivalFor(DateTime date, String topic) {
    final candidates = <DateTime, String>{
      DateTime(2027, 1, 3): 'सफला एकादशी: 3 जनवरी 2027 को; व्रत और पारण की स्थानीय परंपरा के अनुसार समय देखें।',
      DateTime(2027, 1, 14): 'लोहड़ी: 14 जनवरी 2027 को; शाम को अग्नि-पूजन और लोकपरंपराएँ निभाई जाती हैं।',
      DateTime(2027, 1, 15): 'मकर संक्रांति और पोंगल: 15 जनवरी 2027 को; स्नान, दान और फसल उत्सव की परंपराएँ क्षेत्रानुसार होती हैं।',
      DateTime(2027, 1, 18): 'पौष पुत्रदा एकादशी: 18 जनवरी 2027 को; तिथि और पारण स्थानीय पंचांग से मिलाएँ।',
      DateTime(2027, 1, 22): 'पौष पूर्णिमा: 22 जनवरी 2027 को; स्नान-दान की परंपरा स्थान के अनुसार रहती है।',
      DateTime(2027, 1, 25): 'सकट चौथ: 25 जनवरी 2027 को; चंद्रोदय और व्रत-समापन का स्थानीय समय देखें।',
    };
    final upcoming = candidates.entries.where((e) => !e.key.isBefore(DateTime(date.year,date.month,date.day))).toList()..sort((a,b)=>a.key.compareTo(b.key));
    if (upcoming.isEmpty) return 'इस तारीख के लिए निकटवर्ती पर्व की सत्यापित सूची उपलब्ध नहीं है; गलत पर्व दिखाने के बजाय सूचना रोकी गई है।';
    final next = upcoming.first;
    final days = next.key.difference(DateTime(date.year,date.month,date.day)).inDays;
    return 'अगला पर्व (${days == 0 ? 'आज' : '$days दिन बाद'}): ${next.value}';
  }
  // A topic is live in the app when tapping it shows today's date-indexed content.
  int get liveTopicCount => dailyServiceCatalogue.where((item) => item.hasDailyContent).length;
  int get externalLiveTopicCount => dailyServiceCatalogue.where((item) => item.hasExternalLiveData).length;
  int get remainingDailyContentTopics => dailyServiceCatalogue.length - liveTopicCount;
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
        if(temp is num && humidity is num) { final wind=current['wind_speed_10m']; result['मौसम']='हरिद्वार: '+temp.round().toString()+'°C • नमी '+humidity.round().toString()+'% • हवा '+(wind is num ? wind.round().toString() : '—')+' km/h • वर्षा '+(rain is num?rain:0).toString()+' mm'; }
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
    const keys=<String>['तिथि','हिंदी महीना','मौसम','डॉलर-रुपया','सुविचार','कहानी','पहेली','श्लोक','चौपाई','सरकारी कागज','घरेलू सुझाव','व्रत-त्यौहार','सरकारी योजना','नौकरी सवाल','अंग्रेजी शब्द','गणित पहेली','स्वास्थ्य सुझाव','खेती सुझाव','बचत सुझाव','बच्चे की पढ़ाई','महिला सुझाव','बुजुर्ग सुझाव','दुकान सुझाव','यात्रा सुझाव'];
    final labels = {for (final key in keys) key: (hi ? key : key)};
    final visible=keys.where(data.containsKey).toList();
    if(visible.isEmpty)return const SizedBox.shrink();
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[Expanded(child:Text(hi?'आज की जानकारी':'Today at a glance',style:const TextStyle(fontSize:18,fontWeight:FontWeight.w900))),IconButton(tooltip:hi?'फिर से अपडेट करें':'Refresh',onPressed:()=>setState(()=>_future=DailyUpdateEngine.instance.loadHomeCards()),icon:const Icon(Icons.refresh))]),
      GridView.builder(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,childAspectRatio:2.8,crossAxisSpacing:8,mainAxisSpacing:8),itemCount:visible.length,itemBuilder:(context,index){final key=visible[index];return Container(padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:Theme.of(context).colorScheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(12)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.center,children:[Text(labels[key]!,style:const TextStyle(fontSize:11,fontWeight:FontWeight.w800)),Text(data[key]!,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:12))]));}),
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
  late Future<Map<String,String>> _solar;
  @override void initState() {
    super.initState();
    _live = DailyUpdateEngine.instance.loadHomeCards();
    _solar = DailyUpdateEngine.instance.loadSolarTimes();
  }
  @override Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    final now = DateTime.now();
    final engine = DailyUpdateEngine.instance;
    final group = widget.item.contentGroup;
    final content = engine.dailyContentFor(widget.item, now);
    return Scaffold(
      appBar: AppBar(title: Text(widget.item.name)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(widget.item.name, style: Theme.of(context).textTheme.titleLarge),\n        const SizedBox(height: 4),\n        Text(group, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        Text('\${now.day.toString().padLeft(2,'0')}-\${now.month.toString().padLeft(2,'0')}-\${now.year}', style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 12),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Text(content, style: Theme.of(context).textTheme.bodyLarge))),
        if (widget.item.hasExternalLiveData)
          FutureBuilder<Map<String,String>>(
            future: _live,
            builder: (context, snapshot) {
              final key = widget.item.id == 'भाव-पैसा-06' ? 'डॉलर-रुपया' : 'मौसम';
              final value = snapshot.data?[key];
              if (value == null) return const SizedBox.shrink();
              return Card(child: ListTile(leading: const Icon(Icons.wifi), title: Text(hi ? 'सत्यापित लाइव डेटा' : 'Verified live data'), subtitle: Text(value)));
            },
          ),
        const SizedBox(height: 12),
        Text(hi ? 'आपके स्थान का सूर्योदय-सूर्यास्त' : 'Sunrise and sunset for your location', style: Theme.of(context).textTheme.titleMedium),
        FutureBuilder<Map<String,String>>(
          future: _solar,
          builder: (context, snapshot) {
            if (snapshot.hasError) return Text(hi ? 'स्थान अनुमति दें और GPS चालू करें; समय की गणना ऐप में होगी।' : 'Enable location permission and GPS; times are calculated on-device.');
            if (!snapshot.hasData) return const Padding(padding: EdgeInsets.all(8), child: LinearProgressIndicator());
            return Card(child: ListTile(leading: const Icon(Icons.wb_sunny_outlined), title: Text('\${hi ? 'सूर्योदय' : 'Sunrise'}: \${snapshot.data!['सूर्योदय']}'), subtitle: Text('\${hi ? 'सूर्यास्त' : 'Sunset'}: \${snapshot.data!['सूर्यास्त']}')));
          },
        ),
      ]),
    );
  }
}

class DailyCategoriesScreen extends StatefulWidget {
 const DailyCategoriesScreen({super.key});
 @override State<DailyCategoriesScreen> createState()=>_DailyCategoriesScreenState();
}
class _DailyCategoriesScreenState extends State<DailyCategoriesScreen>{
 final controller=TextEditingController(); String query='';
 @override void dispose(){controller.dispose();super.dispose();}
 @override Widget build(BuildContext context){
  final hi=Localizations.localeOf(context).languageCode!='en';
  final filtered=dailyServiceCatalogue.where((e)=>('${e.category} ${e.name}').toLowerCase().contains(query.toLowerCase())).toList();
  return Scaffold(appBar:AppBar(title:Text(hi?'दैनिक सेवाएँ • 500':'Daily services • 500')),body:Column(children:[
   Padding(padding:const EdgeInsets.all(12),child:TextField(controller:controller,onChanged:(v)=>setState(()=>query=v),decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:hi?'सेवा या कैटेगरी खोजें':'Search service or category',border:const OutlineInputBorder()))),
   Expanded(child:ListView.builder(itemCount:filtered.length,itemBuilder:(context,index){final item=filtered[index];return ListTile(title:Text(item.name),subtitle:Text(item.category),trailing:const Icon(Icons.chevron_right),onTap:()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>DailyServiceContentScreen(item:item))));}))
  ]));
 }
}
