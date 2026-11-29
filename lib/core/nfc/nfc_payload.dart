import 'dart:convert';
import 'dart:typed_data';

import 'package:ndef_record/ndef_record.dart';

/// What we write on (and read from) a venue's NFC card.
///
/// The card carries two NDEF records:
///  1. a web link `https://api.qazan.app/t/<token>`. An unlocked iPhone reads
///     it in the background and offers to open Qazan (universal link); on
///     Android it is the record the system dispatches on;
///  2. an Android Application Record, so tapping the card opens Qazan even
///     when the app is closed.
///
/// Cards written before the link existed carry the token in an external
/// record `qazan.az:tag` instead; both are read.
///
/// The token alone is not a credential: the server also checks the chip's
/// UID (or, for a background link read, the venue geofence), the per-user
/// cooldown and the daily cap.
class NfcPayload {
  const NfcPayload._();

  static const String externalType = 'qazan.az:tag';
  static const String androidPackage = 'az.qazan.app';
  static const String _aarType = 'android.com:pkg';

  /// Host and path of the card link. Must match the iOS associated domain,
  /// the Android NDEF filter and the server's apple-app-site-association.
  static const String linkHost = 'api.qazan.app';
  static const String linkPath = '/t/';

  /// NDEF URI identifier code for "https://".
  static const int _httpsPrefix = 0x04;

  static String linkFor(String token) => 'https://$linkHost$linkPath$token';

  /// Message to write onto a blank tag during provisioning.
  static NdefMessage messageFor(String token) {
    return NdefMessage(
      records: <NdefRecord>[
        NdefRecord(
          typeNameFormat: TypeNameFormat.wellKnown,
          type: Uint8List.fromList(<int>[0x55]), // 'U'
          identifier: Uint8List(0),
          payload: Uint8List.fromList(<int>[
            _httpsPrefix,
            ...utf8.encode('$linkHost$linkPath$token'),
          ]),
        ),
        NdefRecord(
          typeNameFormat: TypeNameFormat.external,
          type: Uint8List.fromList(utf8.encode(_aarType)),
          identifier: Uint8List(0),
          payload: Uint8List.fromList(utf8.encode(androidPackage)),
        ),
      ],
    );
  }

  /// Pulls the token out of a tag's message, or null when the tag is not ours.
  static String? tokenOf(NdefMessage? message) {
    if (message == null) return null;
    for (final NdefRecord r in message.records) {
      final String type = utf8.decode(r.type, allowMalformed: true);
      if (type == externalType) {
        final String token = utf8.decode(r.payload, allowMalformed: true).trim();
        if (token.isNotEmpty) return token;
      }
      if (r.typeNameFormat == TypeNameFormat.wellKnown &&
          type == 'U' &&
          r.payload.isNotEmpty) {
        final String rest =
            utf8.decode(r.payload.sublist(1), allowMalformed: true);
        final String? token = r.payload.first == _httpsPrefix
            ? tokenFromLink(Uri.tryParse('https://$rest'))
            : tokenFromLink(Uri.tryParse(rest));
        if (token != null) return token;
      }
    }
    return null;
  }

  /// The token in a card link (`https://api.qazan.app/t/<token>`), or null.
  static String? tokenFromLink(Uri? uri) {
    if (uri == null || uri.host != linkHost) return null;
    if (!uri.path.startsWith(linkPath)) return null;
    final String token = uri.path.substring(linkPath.length).trim();
    if (token.isEmpty || token.contains('/')) return null;
    return token;
  }

  /// Chip serial as uppercase hex ("04A1B2…") — the server binds a card to it.
  static String uidHex(Uint8List? id) {
    if (id == null || id.isEmpty) return '';
    return id
        .map((int b) => b.toRadixString(16).padLeft(2, '0'))
        .join()
        .toUpperCase();
  }
}
