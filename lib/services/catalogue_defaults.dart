class CatalogueDefault {
  final String id, name, description, categoryId;
  final double price;
  const CatalogueDefault(this.id,this.name,this.description,this.categoryId,this.price);
}

const catalogueDefaults = <CatalogueDefault>[
  CatalogueDefault('breakfast_01','पोहा','हल्के मसालों, करी पत्ते, मूंगफली और ताज़ी धनिया से बना हल्का नाश्ता।','breakfast',45),
  CatalogueDefault('breakfast_02','बेसन चीला','ताज़े बेसन और सब्ज़ियों से बना कुरकुरा चीला, हरी चटनी के साथ।','breakfast',55),
  CatalogueDefault('breakfast_03','वेज उपमा','सूजी, सब्ज़ियों और हल्के मसालों से बना दक्षिण भारतीय अंदाज़ का नाश्ता।','breakfast',50),
  CatalogueDefault('breakfast_04','मूंग दाल चीला','भीगी मूंग दाल से बना चीला, धनिया चटनी के साथ।','breakfast',65),
  CatalogueDefault('breakfast_05','मसाला ब्रेड टोस्ट','मसालेदार सब्ज़ियों की फिलिंग वाला सुनहरा टोस्ट।','breakfast',55),
  CatalogueDefault('indian_01','पनीर बटर मसाला','नरम पनीर, मलाईदार टमाटर-काजू ग्रेवी और सुगंधित मसाले।','indian',180),
  CatalogueDefault('indian_02','दाल तड़का','पीली दाल पर जीरा, लहसुन और देसी घी का ताज़ा तड़का।','indian',130),
  CatalogueDefault('indian_03','छोले मसाला','काबुली चने की गाढ़ी पंजाबी ग्रेवी, अदरक और खास मसालों के साथ।','indian',140),
  CatalogueDefault('indian_04','शाही पनीर','पनीर को क्रीमी काजू-प्याज ग्रेवी में पकाया गया।','indian',190),
  CatalogueDefault('indian_05','वेज पुलाव','बासमती चावल, मौसमी सब्ज़ियाँ और साबुत सुगंधित मसाले।','indian',120),
  CatalogueDefault('fast_01','वेज बर्गर','सॉफ्ट बन में कुरकुरी वेज पैटी, सलाद और सिग्नेचर सॉस।','fast_food',95),
  CatalogueDefault('fast_02','वेज पिज़्ज़ा','थिन क्रस्ट पर चीज़, शिमला मिर्च, प्याज़, टमाटर और ऑलिव।','fast_food',165),
  CatalogueDefault('fast_03','ग्रिल्ड वेज सैंडविच','सब्ज़ियों और चीज़ से भरा सुनहरा ग्रिल्ड सैंडविच।','fast_food',85),
  CatalogueDefault('fast_04','फ्रेंच फ्राइज','बाहर से कुरकुरे और अंदर से मुलायम गोल्डन फ्राइज।','fast_food',75),
  CatalogueDefault('fast_05','वेज मोमोज','भाप में पके सब्ज़ियों से भरे मोमोज, लाल चटनी के साथ।','fast_food',90),
  CatalogueDefault('chinese_01','वेज हक्का नूडल्स','तेज़ आंच पर तली सब्ज़ियाँ, नूडल्स और चाइनीज़ सॉस।','chinese',120),
  CatalogueDefault('chinese_02','वेज फ्राइड राइस','लंबे चावल, बारीक सब्ज़ियाँ और हल्के सोया मसाले।','chinese',120),
  CatalogueDefault('chinese_03','चिली पनीर','कुरकुरे पनीर क्यूब्स, शिमला मिर्च और चटपटी सॉस।','chinese',160),
  CatalogueDefault('chinese_04','वेज मंचूरियन','सब्ज़ियों के बॉल्स गाढ़ी मंचूरियन ग्रेवी में।','chinese',145),
  CatalogueDefault('chinese_05','स्प्रिंग रोल','पतली परत में बंद कुरकुरी सब्ज़ियों की फिलिंग।','chinese',110),
  CatalogueDefault('south_01','मसाला डोसा','करारा डोसा, आलू भरावन, सांभर और चटनी के साथ।','south_indian',110),
  CatalogueDefault('south_02','इडली सांभर','नरम स्टीम्ड इडली, सांभर और नारियल चटनी।','south_indian',85),
  CatalogueDefault('south_03','मेदु वडा','दाल से बने कुरकुरे वडा, सांभर के साथ।','south_indian',90),
  CatalogueDefault('south_04','वेज उत्तपम','नरम उत्तपम पर प्याज़, टमाटर और हरी मिर्च।','south_indian',100),
  CatalogueDefault('south_05','लेमन राइस','करी पत्ता, मूंगफली और नींबू के स्वाद वाला चावल।','south_indian',95),
  CatalogueDefault('snacks_01','समोसा','मसालेदार आलू-मटर भरावन वाला सुनहरा कुरकुरा समोसा।','snacks',25),
  CatalogueDefault('snacks_02','ढोकला','नरम खमण ढोकला, राई और करी पत्ते के तड़के के साथ।','snacks',55),
  CatalogueDefault('snacks_03','कचौरी','खस्ता परत में मसालेदार दाल की भरावन।','snacks',35),
  CatalogueDefault('snacks_04','पनीर पकौड़ा','बेसन में लिपटे पनीर के सुनहरे पकौड़े।','snacks',80),
  CatalogueDefault('snacks_05','वेज कटलेट','मिश्रित सब्ज़ियों के मसालेदार कुरकुरे कटलेट।','snacks',60),
  CatalogueDefault('chaat_01','गोलगप्पे','कुरकुरी पूरी, मसालेदार आलू और खट्टे-मीठे पुदीना पानी के साथ।','chaat_street_food',50),
  CatalogueDefault('chaat_02','आलू टिक्की','तवे पर कुरकुरी सेंकी आलू टिक्की, चटनी और मसालों के साथ।','chaat_street_food',65),
  CatalogueDefault('chaat_03','पापड़ी चाट','कुरकुरी पापड़ी, दही, इमली-धनिया चटनी और सेव।','chaat_street_food',75),
  CatalogueDefault('chaat_04','दही भल्ले','मुलायम दाल भल्ले, दही, मीठी चटनी और भुना जीरा।','chaat_street_food',80),
  CatalogueDefault('chaat_05','समोसा चाट','समोसे के साथ छोले, दही, चटनियाँ और बारीक सेव।','chaat_street_food',85),
  CatalogueDefault('paratha_01','आलू पराठा','मसालेदार आलू से भरा पराठा, दही और अचार के साथ।','paratha_kulcha',75),
  CatalogueDefault('paratha_02','गोभी पराठा','ताज़ी गोभी और मसालों की भरावन वाला पराठा।','paratha_kulcha',80),
  CatalogueDefault('paratha_03','पनीर पराठा','पनीर, हरी धनिया और हल्के मसालों से भरा पराठा।','paratha_kulcha',100),
  CatalogueDefault('paratha_04','अमृतसरी कुलचा','मसालेदार आलू भरावन वाला कुलचा, छोले और प्याज़ के साथ।','paratha_kulcha',125),
  CatalogueDefault('paratha_05','छोले कुलचे','मुलायम कुलचे के साथ मसालेदार पंजाबी छोले।','paratha_kulcha',115),
];


/// Returns the bundled photo path for one of the 40 default catalogue dishes.
String? catalogueDishAsset(String name) {
  final index = catalogueDefaults.indexWhere((dish) => dish.name == name);
  if (index < 0) return null;
  return 'assets/images/dishes/dish_${(index + 1).toString().padLeft(2, '0')}.jpg';
}
