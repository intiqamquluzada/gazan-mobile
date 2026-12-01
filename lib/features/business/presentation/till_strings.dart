// Copy for the till window (cashier) and the customer's visit screen.
// Azerbaijani is the fallback; {n}, {t} are filled in by the getters.
import '../../../core/i18n/strings.dart';

extension TillStrings on S {
  String _t(String key, String az) => _till[lang]?[key] ?? az;

  String get tTitle => _t('title', 'Müştəri kassada');
  String tCoinsHere(int n) =>
      _t('coinsHere', 'Bu məkanda {n} coin').replaceAll('{n}', '$n');
  String tTimeLeft(int min) =>
      _t('timeLeft', 'Pəncərə {n} dəq açıqdır').replaceAll('{n}', '$min');

  String get tStamps => _t('stamps', 'Möhür vur');
  String get tNoPrograms => _t('noPrograms',
      'Açıq möhür kampaniyası yoxdur. Proqramlar bölməsində yarat.');
  String tGiftReady(String gift) =>
      _t('giftReady', 'Hədiyyə hazırdır: {t}').replaceAll('{t}', gift);

  String get tCoins => _t('coins', 'Coin əlavə et');
  String get tCoinsHint => _t('coinsHint', 'Başqa məbləğ');
  String get tAdd => _t('add', 'Əlavə et');

  String get tGifts => _t('gifts', 'Hazır hədiyyələr');
  String get tNoGifts => _t('noGifts', 'İstifadə ediləcək hədiyyə yoxdur.');
  String get tHandOver => _t('handOver', 'Ver');

  String get tCatalog => _t('catalog', 'Coinlə al');
  String get tNoCatalog => _t('noCatalog',
      'Coin kataloqu boşdur. Proqramlar → Hədiyyə kataloqu.');
  String tCost(int n) => _t('cost', '{n} coin').replaceAll('{n}', '$n');
  String get tTake => _t('take', 'Al və ver');
  String tNeedMore(int n) =>
      _t('needMore', '{n} coin çatmır').replaceAll('{n}', '$n');

  String get tVisit => _t('visit', 'Bu ziyarətdə');
  String get tNothingYet => _t('nothingYet', 'Hələ heç nə edilməyib.');
  String tEvStamp(int n, String t) =>
      _t('evStamp', '+{n} möhür · {t}').replaceAll('{n}', '$n').replaceAll('{t}', t);
  String tEvCoins(int n) => _t('evCoins', '+{n} coin').replaceAll('{n}', '$n');
  String tEvUse(String t) =>
      _t('evUse', 'Hədiyyə verildi · {t}').replaceAll('{t}', t);
  String tEvBuy(String t, int n) => _t('evBuy', '{t} · −{n} coin')
      .replaceAll('{t}', t)
      .replaceAll('{n}', '$n');

  String get tDone => _t('done', 'Bitir');
  String get tGone => _t('gone', 'Pəncərə bağlandı.');

  // Customer phone.
  String get tWaitTitle => _t('waitTitle', 'Kassada pəncərən açıldı');
  String get tWaitBody => _t('waitBody',
      'Kassir möhür, coin və hədiyyələrini buradan əlavə edəcək. Bu ekranı açıq saxla.');
  String get tWaitDone => _t('waitDone', 'Hazırdır, təşəkkürlər!');
}

const Map<String, Map<String, String>> _till = <String, Map<String, String>>{
  'tr': <String, String>{
    'title': 'Müşteri kasada',
    'coinsHere': 'Bu mekânda {n} coin',
    'timeLeft': 'Pencere {n} dk açık',
    'stamps': 'Damga ekle',
    'noPrograms': 'Açık damga kampanyası yok. Programlar bölümünden oluştur.',
    'giftReady': 'Hediye hazır: {t}',
    'coins': 'Coin ekle',
    'coinsHint': 'Başka tutar',
    'add': 'Ekle',
    'gifts': 'Hazır hediyeler',
    'noGifts': 'Kullanılacak hediye yok.',
    'handOver': 'Ver',
    'catalog': 'Coin ile al',
    'noCatalog': 'Coin kataloğu boş. Programlar → Hediye kataloğu.',
    'cost': '{n} coin',
    'take': 'Al ve ver',
    'needMore': '{n} coin eksik',
    'visit': 'Bu ziyarette',
    'nothingYet': 'Henüz bir şey yapılmadı.',
    'evStamp': '+{n} damga · {t}',
    'evCoins': '+{n} coin',
    'evUse': 'Hediye verildi · {t}',
    'evBuy': '{t} · −{n} coin',
    'done': 'Bitir',
    'gone': 'Pencere kapandı.',
    'waitTitle': 'Kasada senin için pencere açıldı',
    'waitBody': 'Kasiyer damga, coin ve hediyelerini buradan ekleyecek. Bu ekranı açık tut.',
    'waitDone': 'Tamamdır, teşekkürler!',
  },
  'en': <String, String>{
    'title': 'Customer at the till',
    'coinsHere': '{n} coins at this venue',
    'timeLeft': 'Window open for {n} min',
    'stamps': 'Add stamps',
    'noPrograms': 'No open stamp campaign. Create one under Programs.',
    'giftReady': 'Gift ready: {t}',
    'coins': 'Add coins',
    'coinsHint': 'Other amount',
    'add': 'Add',
    'gifts': 'Ready gifts',
    'noGifts': 'No gifts to hand over.',
    'handOver': 'Give',
    'catalog': 'Take for coins',
    'noCatalog': 'The coin catalog is empty. Programs → Gift catalog.',
    'cost': '{n} coins',
    'take': 'Take & give',
    'needMore': '{n} coins short',
    'visit': 'This visit',
    'nothingYet': 'Nothing done yet.',
    'evStamp': '+{n} stamp · {t}',
    'evCoins': '+{n} coins',
    'evUse': 'Gift handed over · {t}',
    'evBuy': '{t} · −{n} coins',
    'done': 'Done',
    'gone': 'The window has closed.',
    'waitTitle': 'Your window is open at the till',
    'waitBody': 'The cashier adds your stamps, coins and gifts from there. Keep this screen open.',
    'waitDone': 'All set, thank you!',
  },
  'ru': <String, String>{
    'title': 'Клиент у кассы',
    'coinsHere': '{n} coin в этом заведении',
    'timeLeft': 'Окно открыто {n} мин',
    'stamps': 'Поставить штамп',
    'noPrograms': 'Нет открытых акций со штампами. Создайте в разделе «Программы».',
    'giftReady': 'Подарок готов: {t}',
    'coins': 'Начислить coin',
    'coinsHint': 'Другая сумма',
    'add': 'Начислить',
    'gifts': 'Готовые подарки',
    'noGifts': 'Нет подарков к выдаче.',
    'handOver': 'Выдать',
    'catalog': 'За coin',
    'noCatalog': 'Каталог за coin пуст. Программы → Каталог подарков.',
    'cost': '{n} coin',
    'take': 'Выдать за coin',
    'needMore': 'Не хватает {n} coin',
    'visit': 'В этот визит',
    'nothingYet': 'Пока ничего не сделано.',
    'evStamp': 'Штампы: +{n} · {t}',
    'evCoins': '+{n} coin',
    'evUse': 'Подарок выдан · {t}',
    'evBuy': '{t} · −{n} coin',
    'done': 'Готово',
    'gone': 'Окно закрыто.',
    'waitTitle': 'Ваше окно открыто на кассе',
    'waitBody': 'Кассир начислит штампы и coin и выдаст подарки. Не закрывайте этот экран.',
    'waitDone': 'Готово, спасибо!',
  },
};
