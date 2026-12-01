// Number + word with the right grammatical form. Russian needs three forms
// (1 штамп, 2 штампа, 5 штампов); English needs singular / plural;
// Azerbaijani and Turkish keep the noun singular after a number.
import 'strings.dart';

extension PluralStrings on S {
  String _ruForm(int n, String one, String few, String many) {
    final int n100 = n.abs() % 100;
    final int n10 = n100 % 10;
    if (n100 >= 11 && n100 <= 14) return many;
    if (n10 == 1) return one;
    if (n10 >= 2 && n10 <= 4) return few;
    return many;
  }

  String _count(int n, String word, String enOne, String ruOne, String ruFew,
      String ruMany) {
    switch (lang) {
      case 'ru':
        return '$n ${_ruForm(n, ruOne, ruFew, ruMany)}';
      case 'en':
        return '$n ${n == 1 ? enOne : word}';
      default:
        return '$n $word';
    }
  }

  /// "3 möhür", "3 damga", "3 stamps", "3 штампа".
  String stampCount(int n) =>
      _count(n, stampWord, 'stamp', 'штамп', 'штампа', 'штампов');

  /// "4 ziyarət", "4 ziyaret", "4 visits", "4 визита".
  String visitCount(int n) =>
      _count(n, visitsWord, 'visit', 'визит', 'визита', 'визитов');

  /// "2 hədiyyə", "2 hediye", "2 gifts", "2 подарка".
  String rewardCount(int n) =>
      _count(n, rewardWord, 'gift', 'подарок', 'подарка', 'подарков');

  /// "7 gün", "7 days", "7 дней".
  String dayCount(int n) => _count(n, daysWord, 'day', 'день', 'дня', 'дней');
}
