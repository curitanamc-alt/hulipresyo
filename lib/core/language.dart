import 'package:flutter/material.dart';

enum AppLanguage { en, tl }

class LanguageController extends ChangeNotifier {
  AppLanguage _language = AppLanguage.en;
  AppLanguage get language => _language;

  void toggle() {
    _language =
        _language == AppLanguage.en ? AppLanguage.tl : AppLanguage.en;
    notifyListeners();
  }

  void set(AppLanguage language) {
    if (_language != language) {
      _language = language;
      notifyListeners();
    }
  }
}

class LanguageScope extends InheritedNotifier<LanguageController> {
  const LanguageScope({
    super.key,
    required LanguageController controller,
    required super.child,
  }) : super(notifier: controller);

  static LanguageController of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<LanguageScope>()!
        .notifier!;
  }
}

String tr(BuildContext context, String key) {
  final language = LanguageScope.of(context).language;
  final entry = _translations[key];
  if (entry == null) return key;
  return entry[language] ?? entry[AppLanguage.en] ?? key;
}

const Map<String, Map<AppLanguage, String>> _translations = {
  'Fish Inventory': {AppLanguage.en: 'Fish Inventory', AppLanguage.tl: 'Imbentaryo ng Isda'},
  'Add a Fish': {AppLanguage.en: 'Add a Fish', AppLanguage.tl: 'Magdagdag ng Isda'},
  'Search fish species...': {AppLanguage.en: 'Search fish species...', AppLanguage.tl: 'Maghanap ng isda...'},
  'All': {AppLanguage.en: 'All', AppLanguage.tl: 'Lahat'},
  'fish species': {AppLanguage.en: 'fish species', AppLanguage.tl: 'uri ng isda'},
  'No fish species yet.': {AppLanguage.en: 'No fish species yet.', AppLanguage.tl: 'Wala pang isda.'},
  'No fish found.': {AppLanguage.en: 'No fish found.', AppLanguage.tl: 'Walang nahanap.'},
  'Tap to view info': {AppLanguage.en: 'Tap to view info', AppLanguage.tl: 'Pindutin para sa info'},
  'per kg': {AppLanguage.en: 'per kg', AppLanguage.tl: 'bawat kg'},
  'Habitat': {AppLanguage.en: 'Habitat', AppLanguage.tl: 'Tirahan'},
  'Peak season': {AppLanguage.en: 'Peak season', AppLanguage.tl: 'Peak season'},
  'About this fish': {AppLanguage.en: 'About this fish', AppLanguage.tl: 'Tungkol sa isdang ito'},
  'No description available.': {AppLanguage.en: 'No description available.', AppLanguage.tl: 'Walang deskripsyon.'},
  'Set Price Alert': {AppLanguage.en: 'Set Price Alert', AppLanguage.tl: 'Mag-set ng Price Alert'},
  'Estimate Earnings': {AppLanguage.en: 'Estimate Earnings', AppLanguage.tl: 'Tantyahin ang Kita'},
  'Close': {AppLanguage.en: 'Close', AppLanguage.tl: 'Isara'},
  'Admin SRP': {AppLanguage.en: 'Admin SRP', AppLanguage.tl: 'Admin SRP'},
  'Current average': {AppLanguage.en: 'Current average', AppLanguage.tl: 'Kasalukuyang average'},
  'No price data': {AppLanguage.en: 'No price data', AppLanguage.tl: 'Walang datos ng presyo'},
  'Language': {AppLanguage.en: 'Language', AppLanguage.tl: 'Wika'},
  'English': {AppLanguage.en: 'English', AppLanguage.tl: 'Ingles'},
  'Tagalog': {AppLanguage.en: 'Tagalog', AppLanguage.tl: 'Tagalog'},
  'Profile': {AppLanguage.en: 'Profile', AppLanguage.tl: 'Profile'},
  'Home': {AppLanguage.en: 'Home', AppLanguage.tl: 'Home'},
};
