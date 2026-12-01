import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:qazan/features/profile/application/profile_settings_controller.dart';

void main() {
  test('the phone language wins when the app speaks it', () {
    expect(firstLaunchLanguage(const <Locale>[Locale('ru', 'AZ')]), 'ru');
    expect(firstLaunchLanguage(const <Locale>[Locale('tr', 'TR')]), 'tr');
    expect(firstLaunchLanguage(const <Locale>[Locale('az', 'AZ')]), 'az');
  });

  test('an English phone follows its region', () {
    expect(firstLaunchLanguage(const <Locale>[Locale('en', 'AZ')]), 'az');
    expect(firstLaunchLanguage(const <Locale>[Locale('en', 'TR')]), 'tr');
    expect(firstLaunchLanguage(const <Locale>[Locale('en', 'US')]), 'en');
    expect(firstLaunchLanguage(const <Locale>[Locale('de')]), 'en');
  });

  test('a secondary language the app speaks is used', () {
    expect(
        firstLaunchLanguage(const <Locale>[Locale('en', 'GB'), Locale('az')]),
        'az');
  });
}
