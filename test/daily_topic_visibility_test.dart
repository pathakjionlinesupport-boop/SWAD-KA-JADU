import 'package:flutter_test/flutter_test.dart';
import 'package:swad_ka_jadu/services/daily_update_engine.dart';

void main() {
  const hiddenIds = <String>{
    'भाव-पैसा-01', 'भाव-पैसा-02', 'भाव-पैसा-03', 'भाव-पैसा-04', 'भाव-पैसा-05',
    'सरकारी स्कीम-ID-01',
    'नौकरी-परीक्षा-01', 'नौकरी-परीक्षा-02', 'नौकरी-परीक्षा-08', 'नौकरी-परीक्षा-09',
    'यात्रा-स्थानीय-02', 'यात्रा-स्थानीय-03',
  };

  test('all 500 topics have exactly one visibility state', () {
    expect(dailyServiceCatalogue.length, 500);
    expect(dailyServiceCatalogue.map((item) => item.id).toSet().length, 500);
    expect(dailyServiceCatalogue.where((item) => hiddenIds.contains(item.id)).length, 12);
    expect(dailyServiceCatalogue.where((item) => item.hasExternalLiveData).length, 5);
    expect(dailyServiceCatalogue.where((item) => !hiddenIds.contains(item.id) && !item.hasExternalLiveData && item.hasDailyContent).length, 483);
    expect(dailyServiceCatalogue.where((item) => !hiddenIds.contains(item.id) && !item.hasExternalLiveData && !item.hasDailyContent), isEmpty);
    expect(
      dailyServiceCatalogue
          .where((item) => item.contentGroup.isEmpty && !item.hasExternalLiveData)
          .map((item) => item.id)
          .toSet(),
      hiddenIds,
    );
  });
}
