import 'package:flutter/material.dart';
import '../services/app_settings.dart';
import '../services/world_directory_service.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_identity.dart';
import 'customer_flow.dart' show CustomerLoginScreen;

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});
  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  String _language = 'hi';
  String _country = 'IN';
  String _countryName = 'India';
  String _currency = 'INR';
  final _city = TextEditingController();
  final _countrySearch = TextEditingController();

  @override
  void initState() {
    super.initState();
    _language = AppSettings.instance.language.value;
    _country = AppSettings.instance.country.value;
    _countryName = AppSettings.instance.countryName.value;
    _currency = AppSettings.instance.currencyCode.value;
    _city.text = AppSettings.instance.city.value;
  }

  Future<void> _continue() async {
    if (_city.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_language == 'hi' ? 'आगे बढ़ने से पहले अपना शहर लिखें।' : 'Enter your city before continuing.')));
      return;
    }
    await AppSettings.instance.saveSelection(
      languageCode: _language,
      countryCode: _country,
      countryDisplayName: _countryName,
      currency: _currency,
      cityName: _city.text.trim(),
    );
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => CustomerLoginScreen()),
    );
  }

  @override
  void dispose() { _city.dispose(); _countrySearch.dispose(); super.dispose(); }

  Future<void> _chooseCountry() async {
    final countries = WorldDirectoryService.instance.countries();
    final selected = await showModalBottomSheet<WorldCountry>(
      context: context, isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(builder: (sheetContext, setSheetState) => SafeArea(
        child: SizedBox(height: MediaQuery.of(sheetContext).size.height * .78,
          child: Column(children: [
            Padding(padding: const EdgeInsets.all(12), child: TextField(
              controller: _countrySearch,
              onChanged: (_) => setSheetState(() {}),
              decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: _language == 'hi' ? 'देश खोजें' : 'Search country'),
            )),
            Expanded(child: FutureBuilder<List<WorldCountry>>(
              future: countries,
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Padding(padding: const EdgeInsets.all(20), child: Text(_language == 'hi' ? 'देशों की सूची अभी उपलब्ध नहीं है। कृपया इंटरनेट जाँचकर दोबारा प्रयास करें।' : 'The country list is temporarily unavailable. Please check your internet connection and try again.', textAlign: TextAlign.center)));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final q = _countrySearch.text.trim().toLowerCase();
                final list = snapshot.data!.where((item) => q.isEmpty || item.name.toLowerCase().contains(q) || item.code.toLowerCase() == q).toList();
                return ListView.builder(itemCount: list.length, itemBuilder: (context, index) {
                  final item = list[index];
                  return ListTile(
                    title: Text(item.name),
                    subtitle: Text('${item.code} · ${item.currencyCode.isEmpty ? 'Currency not listed' : item.currencyCode + ' ' + item.currencySymbol}'),
                    onTap: () => Navigator.pop(sheetContext, item),
                  );
                });
              },
            )),
          ]),
        ),
      )),
    );
    _countrySearch.clear();
    if (selected != null && mounted) setState(() {
      _country = selected.code;
      _countryName = selected.name;
      _currency = selected.currencyCode;
    });
  }

  @override
  Widget build(BuildContext context) {
    final hi = _language == 'hi';
    return Scaffold(
      backgroundColor: const Color(0xFF082F24),
      body: SafeArea(
        child: LayoutBuilder(builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 36),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(22, 28, 22, 26),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [Color(0xFF0C4935), Color(0xFF073326), Color(0xFF0B241C)],
                ),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: AppTheme.gold, width: 1.5),
                boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 28, offset: Offset(0, 12))],
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Container(
                  width: 104, height: 104,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Colors.white, Color(0xFFFFD978)]),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.gold, width: 3),
                  ),
                  child: BrandEmblem(size: 88),
                ),
                const SizedBox(height: 22),
                Text(hi ? 'सेवा संगम' : 'SEVA SANGAM',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFFFD978), fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                const SizedBox(height: 10),
                Text(hi ? 'हर सेवा, एक ही जगह' : 'Every Service, One Destination',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 42),
                Text(hi ? 'अपनी भाषा चुनें' : 'CHOOSE YOUR LANGUAGE',
                  style: const TextStyle(color: Color(0xFFFFD978), fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: .8)),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(child: _languageButton('हिंदी', 'hi')),
                  const SizedBox(width: 12),
                  Expanded(child: _languageButton('English', 'en')),
                ]),
                const SizedBox(height: 22),
                Align(alignment: Alignment.centerLeft, child: Text(hi ? 'अपना देश और शहर चुनें' : 'CHOOSE YOUR COUNTRY AND CITY', style: const TextStyle(color: Color(0xFFFFD978), fontWeight: FontWeight.w900))),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _chooseCountry,
                  icon: const Icon(Icons.public_rounded),
                  label: Text('$_countryName ($_country) · ${_currency.isEmpty ? (hi ? 'मुद्रा उपलब्ध नहीं' : 'Currency unavailable') : _currency}', maxLines: 2, overflow: TextOverflow.ellipsis),
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54), minimumSize: const Size.fromHeight(50)),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _city,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(labelText: hi ? 'शहर / City' : 'City', labelStyle: const TextStyle(color: Colors.white70), prefixIcon: const Icon(Icons.location_city, color: Colors.white70), enabledBorder: const OutlineInputBorder(borderSide: BorderSide(color: Colors.white54)), focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFFFD978))),),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity, height: 60,
                  child: ElevatedButton(
                    onPressed: _continue,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFD978),
                      foregroundColor: const Color(0xFF073326),
                      elevation: 10,
                      shadowColor: AppTheme.gold.withOpacity(.55),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    ),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(hi ? 'आगे बढ़ें' : 'GET STARTED',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: .4)),
                      const SizedBox(width: 10),
                      const Icon(Icons.arrow_forward_rounded, size: 22),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        )),
      ),
    );
  }

  Widget _languageButton(String label, String code) {
    final selected = _language == code;
    return OutlinedButton(
      onPressed: () => setState(() => _language = code),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        backgroundColor: selected ? const Color(0xFFFFD978) : Colors.white.withOpacity(.07),
        foregroundColor: selected ? const Color(0xFF073326) : Colors.white,
        side: BorderSide(color: selected ? AppTheme.gold : Colors.white54, width: selected ? 2 : 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
      child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
    );
  }
}
