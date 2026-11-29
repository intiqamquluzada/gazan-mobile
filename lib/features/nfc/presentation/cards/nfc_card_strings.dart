// Plain-language copy for the NFC card screens (business + admin).
// Azerbaijani is the fallback; {n}, {c}, {t} are filled in by the getters.
import '../../../../core/i18n/strings.dart';

extension NfcCardStrings on S {
  String _c(String key, String az) => _cards[lang]?[key] ?? az;

  // How it works.
  String get cHowTitle => _c('howTitle', 'Kartlar necə işləyir');
  String get cHowEarn => _c('howEarn',
      'Qazandıran kart: müştəri telefonunu toxundurur, möhür və ya coin qazanır.');
  String get cHowSpend => _c('howSpend',
      'Hədiyyə kartı: müştəri toxundurur, kassada onun hədiyyələri və coinləri açılır.');
  String get cHowPlace => _c('howPlace',
      'Kartı kassaya yapışdır və ona ad ver (məs. «Kassa 1») ki, harada olduğu bilinsin.');

  // Purposes.
  String get cEarnShort => _c('earnShort', 'Qazandırır');
  String get cSpendShort => _c('spendShort', 'Hədiyyə açır');
  String get cEarnTitle => _c('earnTitle', 'Qazandıran kartlar');
  String get cSpendTitle => _c('spendTitle', 'Hədiyyə kartları');
  String get cUnsetTitle => _c('unsetTitle', 'Ayarlanmamış kartlar');
  String get cUnsetBody =>
      _c('unsetBody', 'Bu kart hələ heç nə etmir — ayarla.');
  String get cEarnChoiceBody =>
      _c('earnChoiceBody', 'Toxunanda möhür və ya coin qazanır');
  String get cSpendChoiceBody =>
      _c('spendChoiceBody', 'Toxunanda kassada hədiyyələri açılır');

  // What a card does.
  String cDoesCoins(int n) =>
      _c('doesCoins', 'Hər toxunuşda +{n} coin').replaceAll('{n}', '$n');
  String cDoesStamps(int n, String campaign) =>
      _c('doesStamps', 'Hər toxunuşda +{n} möhür · {c}')
          .replaceAll('{n}', '$n')
          .replaceAll('{c}', campaign);
  String get cDoesSpend =>
      _c('doesSpend', 'Müştərinin hədiyyələrini kassada açır');
  String cLimits(String wait, int cap) =>
      _c('limits', 'Təkrar: {t} · gündə ən çox {n} dəfə')
          .replaceAll('{t}', wait)
          .replaceAll('{n}', '$cap');
  String get cNoName => _c('noName', 'Adsız kart');

  // Activity.
  String cLastTap(String ago) =>
      _c('lastTap', 'Son toxunuş: {t}').replaceAll('{t}', ago);
  String get cNeverTapped => _c('neverTapped', 'Hələ toxunulmayıb');
  String cToday(int n) => _c('today', 'Bu gün: {n}').replaceAll('{n}', '$n');
  String get cJustNow => _c('justNow', 'indicə');
  String cMinAgo(int n) => _c('minAgo', '{n} dəq əvvəl').replaceAll('{n}', '$n');
  String cHourAgo(int n) =>
      _c('hourAgo', '{n} saat əvvəl').replaceAll('{n}', '$n');
  String cDayAgo(int n) => _c('dayAgo', '{n} gün əvvəl').replaceAll('{n}', '$n');

  // Actions.
  String get cSetUp => _c('setUp', 'Ayarla');
  String get cChange => _c('change', 'Dəyiş');
  String get cScanCard => _c('scanCard', 'Kartı oxut');
  String get cScanHint => _c('scanHint',
      'Kartı telefonun arxasına tut — hansı kart olduğunu göstərəcəyik.');
  String get cBlockTitle => _c('blockTitle', 'Kartı bloklayırsan?');
  String get cBlockBody => _c('blockBody',
      'Bu kart yenidən açılana qədər heç nə etməyəcək. İtən və ya oğurlanan kart üçün istifadə et.');

  // Setup sheet.
  String get cStepWhat => _c('stepWhat', 'Bu kart nə edəcək?');
  String get cStepReward => _c('stepReward', 'Nə qazandırsın?');
  String get cCoins => _c('coins', 'Coin');
  String get cStamps => _c('stamps', 'Möhür');
  String get cCoinAmount => _c('coinAmount', 'Hər toxunuşda neçə coin?');
  String get cStampCampaign =>
      _c('stampCampaign', 'Hansı kampaniyaya möhür vursun?');
  String get cStampsPerTap => _c('stampsPerTap', 'Hər toxunuşda neçə möhür?');
  String get cNoCampaign => _c('noCampaign',
      'Açıq möhür kampaniyası yoxdur. Əvvəlcə Kampaniyalar bölməsində yarat.');
  String get cOpenCampaigns => _c('openCampaigns', 'Kampaniyalara keç');
  String get cStepWhere => _c('stepWhere', 'Harada yerləşir?');
  String get cWhereHint => _c('whereHint', 'Məs. Kassa 1');
  List<String> get cQuickPlaces =>
      _c('quickPlaces', 'Kassa 1|Kassa 2|Bar|Giriş').split('|');
  String get cSetupTitle => _c('setupTitle', 'Kartı ayarla');
  String get cAdvanced => _c('advanced', 'Ətraflı ayarlar');
  String get cRepeat => _c('repeat', 'Eyni müştəri yenidən oxuda bilər');
  String get cDailyCap => _c('dailyCap', 'Bir müştəri gündə ən çox');
  String get cNoWait => _c('noWait', 'dərhal');
  String cAfterMin(int n) =>
      _c('afterMin', '{n} dəq sonra').replaceAll('{n}', '$n');
  String cAfterHour(int n) =>
      _c('afterHour', '{n} saat sonra').replaceAll('{n}', '$n');
  String cTimes(int n) => _c('times', '{n} dəfə').replaceAll('{n}', '$n');
  String get cPreviewTitle => _c('previewTitle', 'Müştəri toxunanda');
  String cPreviewCoins(int n) =>
      _c('previewCoins', '+{n} coin qazanacaq.').replaceAll('{n}', '$n');
  String cPreviewStamps(int n, String campaign) =>
      _c('previewStamps', '«{c}» kampaniyasına {n} möhür düşəcək.')
          .replaceAll('{n}', '$n')
          .replaceAll('{c}', campaign);
  String get cPreviewSpend => _c('previewSpend',
      'Kassa ekranında onun hədiyyələri və coinləri açılacaq — kassir onları istifadə olundu kimi qeyd edir.');
  String get cPickPurpose => _c('pickPurpose', 'Kartın nə edəcəyini seç');
  String get cSave => _c('save', 'Yadda saxla');

  // Lists.
  String get cEmptyTitle => _c('emptyTitle', 'Hələ kartın yoxdur');
  String get cEmptyBody => _c('emptyBody',
      'Kartları Qazan komandası verir. Kart gələndə «Kartı oxut» ilə ayarla.');
  String cCount(int n) => _c('count', '{n} kart').replaceAll('{n}', '$n');
  String get cTapSpend => _c('tapSpend', 'Hədiyyə pəncərəsi açıldı');

  // Admin.
  String get cNewCard => _c('newCard', 'Yeni kart');
  String get cVenue => _c('venue', 'Məkan');
  String get cLetOwnerChoose => _c('letOwner', 'Biznes sahibi özü seçsin');
  String get cCreateAndWrite => _c('createWrite', 'Yarat və karta yaz');
  String get cNoVenueCards => _c('noVenueCards', 'Bu məkanın kartı yoxdur');
  String get cWhichVenue => _c('whichVenue', 'Hansı məkan üçün?');
}

const Map<String, Map<String, String>> _cards = <String, Map<String, String>>{
  'en': <String, String>{
    'quickPlaces': 'Till 1|Till 2|Bar|Entrance',
    'setupTitle': 'Set up card',
    'howTitle': 'How cards work',
    'howEarn': 'Earning card: the customer taps their phone and earns a stamp or coins.',
    'howSpend': 'Gift card: the customer taps and their gifts and coins open on the till.',
    'howPlace': 'Stick each card at its spot and name it (e.g. “Till 1”) so you know where it is.',
    'earnShort': 'Earns',
    'spendShort': 'Spends gifts',
    'earnTitle': 'Earning cards',
    'spendTitle': 'Gift cards',
    'unsetTitle': 'Cards not set up',
    'unsetBody': 'This card does nothing yet — set it up.',
    'earnChoiceBody': 'A tap earns a stamp or coins',
    'spendChoiceBody': 'A tap opens their gifts on the till',
    'doesCoins': '+{n} coins per tap',
    'doesStamps': '+{n} stamp per tap · {c}',
    'doesSpend': 'Opens the customer’s gifts on the till',
    'limits': 'Again: {t} · at most {n}× a day',
    'noName': 'Unnamed card',
    'lastTap': 'Last tap: {t}',
    'neverTapped': 'Not tapped yet',
    'today': 'Today: {n}',
    'justNow': 'just now',
    'minAgo': '{n} min ago',
    'hourAgo': '{n} h ago',
    'dayAgo': '{n} d ago',
    'setUp': 'Set up',
    'change': 'Change',
    'scanCard': 'Scan a card',
    'scanHint': 'Hold the card to the back of the phone — we’ll show which card it is.',
    'blockTitle': 'Block this card?',
    'blockBody': 'It will do nothing until you turn it back on. Use it for a lost or stolen card.',
    'stepWhat': 'What will this card do?',
    'stepReward': 'What does it give?',
    'coins': 'Coins',
    'stamps': 'Stamps',
    'coinAmount': 'Coins per tap',
    'stampCampaign': 'Which campaign gets the stamp?',
    'stampsPerTap': 'Stamps per tap',
    'noCampaign': 'No open stamp campaign. Create one under Campaigns first.',
    'openCampaigns': 'Go to campaigns',
    'stepWhere': 'Where is it?',
    'whereHint': 'e.g. Till 1',
    'advanced': 'More settings',
    'repeat': 'Same customer can tap again',
    'dailyCap': 'One customer at most',
    'noWait': 'right away',
    'afterMin': 'after {n} min',
    'afterHour': 'after {n} h',
    'times': '{n}× a day',
    'previewTitle': 'When a customer taps',
    'previewCoins': 'they earn +{n} coins.',
    'previewStamps': '{n} stamp goes to “{c}”.',
    'previewSpend': 'their gifts and coins open on the till screen — the cashier marks what was used.',
    'pickPurpose': 'Choose what the card does',
    'save': 'Save',
    'emptyTitle': 'No cards yet',
    'emptyBody': 'Cards come from the Qazan team. When one arrives, set it up with “Scan a card”.',
    'count': '{n} cards',
    'tapSpend': 'Gift window opened',
    'newCard': 'New card',
    'venue': 'Venue',
    'letOwner': 'Let the venue choose',
    'createWrite': 'Create and write',
    'noVenueCards': 'This venue has no cards',
    'whichVenue': 'For which venue?',
  },
  'ru': <String, String>{
    'quickPlaces': 'Касса 1|Касса 2|Бар|Вход',
    'setupTitle': 'Настройка карты',
    'howTitle': 'Как работают карты',
    'howEarn': 'Карта начисления: клиент прикладывает телефон и получает штамп или coin.',
    'howSpend': 'Карта подарков: клиент прикладывает телефон, и на кассе открываются его подарки и coin.',
    'howPlace': 'Закрепите карту на месте и назовите её (например, «Касса 1»), чтобы было понятно, где она.',
    'earnShort': 'Начисляет',
    'spendShort': 'Подарки',
    'earnTitle': 'Карты начисления',
    'spendTitle': 'Карты подарков',
    'unsetTitle': 'Не настроены',
    'unsetBody': 'Карта пока ничего не делает — настройте её.',
    'earnChoiceBody': 'Касание даёт штамп или coin',
    'spendChoiceBody': 'Касание открывает подарки на кассе',
    'doesCoins': '+{n} coin за касание',
    'doesStamps': '+{n} штамп за касание · {c}',
    'doesSpend': 'Открывает подарки клиента на кассе',
    'limits': 'Повтор: {t} · не больше {n} раз в день',
    'noName': 'Карта без названия',
    'lastTap': 'Последнее касание: {t}',
    'neverTapped': 'Ещё не использовалась',
    'today': 'Сегодня: {n}',
    'justNow': 'только что',
    'minAgo': '{n} мин назад',
    'hourAgo': '{n} ч назад',
    'dayAgo': '{n} дн назад',
    'setUp': 'Настроить',
    'change': 'Изменить',
    'scanCard': 'Считать карту',
    'scanHint': 'Поднесите карту к задней стороне телефона — покажем, какая это карта.',
    'blockTitle': 'Заблокировать карту?',
    'blockBody': 'Карта ничего не будет делать, пока вы её не включите. Для потерянной или украденной карты.',
    'stepWhat': 'Что будет делать карта?',
    'stepReward': 'Что начислять?',
    'coins': 'Coin',
    'stamps': 'Штампы',
    'coinAmount': 'Сколько coin за касание?',
    'stampCampaign': 'В какую акцию ставить штамп?',
    'stampsPerTap': 'Сколько штампов за касание?',
    'noCampaign': 'Нет открытой акции со штампами. Сначала создайте её в разделе «Акции».',
    'openCampaigns': 'К акциям',
    'stepWhere': 'Где она стоит?',
    'whereHint': 'Например, Касса 1',
    'advanced': 'Дополнительно',
    'repeat': 'Тот же клиент может снова',
    'dailyCap': 'Один клиент в день не больше',
    'noWait': 'сразу',
    'afterMin': 'через {n} мин',
    'afterHour': 'через {n} ч',
    'times': '{n} раз',
    'previewTitle': 'Когда клиент приложит телефон',
    'previewCoins': 'он получит +{n} coin.',
    'previewStamps': 'в акцию «{c}» добавится {n} штамп.',
    'previewSpend': 'на кассе откроются его подарки и coin — кассир отмечает, что использовано.',
    'pickPurpose': 'Выберите, что делает карта',
    'save': 'Сохранить',
    'emptyTitle': 'Карт пока нет',
    'emptyBody': 'Карты выдаёт команда Qazan. Когда карта придёт, настройте её через «Считать карту».',
    'count': 'Карт: {n}',
    'tapSpend': 'Открыто окно подарков',
    'newCard': 'Новая карта',
    'venue': 'Заведение',
    'letOwner': 'Пусть выберет заведение',
    'createWrite': 'Создать и записать',
    'noVenueCards': 'У заведения нет карт',
    'whichVenue': 'Для какого заведения?',
  },
  'tr': <String, String>{
    'quickPlaces': 'Kasa 1|Kasa 2|Bar|Giriş',
    'setupTitle': 'Kartı ayarla',
    'howTitle': 'Kartlar nasıl çalışır',
    'howEarn': 'Kazandıran kart: müşteri telefonunu dokundurur, damga veya coin kazanır.',
    'howSpend': 'Hediye kartı: müşteri dokundurur, kasada hediyeleri ve coinleri açılır.',
    'howPlace': 'Her kartı yerine yapıştır ve adını yaz (örn. “Kasa 1”), nerede olduğu belli olsun.',
    'earnShort': 'Kazandırır',
    'spendShort': 'Hediye kullandırır',
    'earnTitle': 'Kazandıran kartlar',
    'spendTitle': 'Hediye kartları',
    'unsetTitle': 'Ayarlanmamış kartlar',
    'unsetBody': 'Bu kart henüz hiçbir şey yapmıyor — ayarla.',
    'earnChoiceBody': 'Dokununca damga veya coin kazanır',
    'spendChoiceBody': 'Dokununca kasada hediyeleri açılır',
    'doesCoins': 'Her dokunuşta +{n} coin',
    'doesStamps': 'Her dokunuşta +{n} damga · {c}',
    'doesSpend': 'Müşterinin hediyelerini kasada açar',
    'limits': 'Tekrar: {t} · günde en çok {n} kez',
    'noName': 'İsimsiz kart',
    'lastTap': 'Son dokunuş: {t}',
    'neverTapped': 'Henüz dokunulmadı',
    'today': 'Bugün: {n}',
    'justNow': 'az önce',
    'minAgo': '{n} dk önce',
    'hourAgo': '{n} saat önce',
    'dayAgo': '{n} gün önce',
    'setUp': 'Ayarla',
    'change': 'Değiştir',
    'scanCard': 'Kartı okut',
    'scanHint': 'Kartı telefonun arkasına tut — hangi kart olduğunu göstereceğiz.',
    'blockTitle': 'Kart engellensin mi?',
    'blockBody': 'Tekrar açılana kadar hiçbir şey yapmaz. Kaybolan veya çalınan kart için kullan.',
    'stepWhat': 'Bu kart ne yapacak?',
    'stepReward': 'Ne kazandırsın?',
    'coins': 'Coin',
    'stamps': 'Damga',
    'coinAmount': 'Her dokunuşta kaç coin?',
    'stampCampaign': 'Hangi kampanyaya damga vursun?',
    'stampsPerTap': 'Her dokunuşta kaç damga?',
    'noCampaign': 'Açık damga kampanyası yok. Önce Kampanyalar bölümünde oluştur.',
    'openCampaigns': 'Kampanyalara git',
    'stepWhere': 'Nerede duruyor?',
    'whereHint': 'örn. Kasa 1',
    'advanced': 'Gelişmiş ayarlar',
    'repeat': 'Aynı müşteri tekrar okutabilir',
    'dailyCap': 'Bir müşteri günde en çok',
    'noWait': 'hemen',
    'afterMin': '{n} dk sonra',
    'afterHour': '{n} saat sonra',
    'times': '{n} kez',
    'previewTitle': 'Müşteri dokununca',
    'previewCoins': '+{n} coin kazanacak.',
    'previewStamps': '“{c}” kampanyasına {n} damga düşecek.',
    'previewSpend': 'kasa ekranında hediyeleri ve coinleri açılır — kasiyer kullanılanları işaretler.',
    'pickPurpose': 'Kartın ne yapacağını seç',
    'save': 'Kaydet',
    'emptyTitle': 'Henüz kartın yok',
    'emptyBody': 'Kartları Qazan ekibi verir. Kart gelince “Kartı okut” ile ayarla.',
    'count': '{n} kart',
    'tapSpend': 'Hediye penceresi açıldı',
    'newCard': 'Yeni kart',
    'venue': 'Mekân',
    'letOwner': 'İşletme kendisi seçsin',
    'createWrite': 'Oluştur ve karta yaz',
    'noVenueCards': 'Bu mekânın kartı yok',
    'whichVenue': 'Hangi mekân için?',
  },
};
