import 'package:flutter/widgets.dart';

class AppText {
  static String get(BuildContext context, String hindi, String english) {
    return Localizations.localeOf(context).languageCode == 'en' ? english : hindi;
  }
}
