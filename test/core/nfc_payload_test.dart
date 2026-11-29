import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ndef_record/ndef_record.dart';
import 'package:qazan/core/nfc/nfc_payload.dart';

void main() {
  // Server tokens are 24 random bytes, base64url → 32 characters.
  const String token = 'qYui6U3kT0aZ_9-Lm2Pq8sVwXyZaBcDe';

  test('a written card reads back to its token', () {
    expect(NfcPayload.tokenOf(NfcPayload.messageFor(token)), token);
  });

  test('the card link leads the message (iPhone background reading)', () {
    final NdefRecord first = NfcPayload.messageFor(token).records.first;
    expect(first.typeNameFormat, TypeNameFormat.wellKnown);
    expect(utf8.decode(first.type), 'U');
    expect(first.payload.first, 0x04); // https://
    expect(utf8.decode(first.payload.sublist(1)), 'api.qazan.app/t/$token');
  });

  test('the message fits an NTAG213 (137 usable bytes)', () {
    int size = 0;
    for (final NdefRecord r in NfcPayload.messageFor(token).records) {
      // short record header: flags + type length + 1-byte payload length
      size += 3 + r.type.length + r.payload.length;
    }
    expect(size + 3, lessThan(137)); // + TLV tag, length, terminator
  });

  test('cards from before the link still read', () {
    final NdefMessage old = NdefMessage(records: <NdefRecord>[
      NdefRecord(
        typeNameFormat: TypeNameFormat.external,
        type: Uint8List.fromList(utf8.encode('qazan.az:tag')),
        identifier: Uint8List(0),
        payload: Uint8List.fromList(utf8.encode(token)),
      ),
    ]);
    expect(NfcPayload.tokenOf(old), token);
  });

  test('only our own links are accepted', () {
    expect(NfcPayload.tokenFromLink(Uri.parse('https://api.qazan.app/t/$token')),
        token);
    expect(NfcPayload.tokenFromLink(Uri.parse('https://evil.example/t/$token')),
        isNull);
    expect(NfcPayload.tokenFromLink(Uri.parse('https://api.qazan.app/x/$token')),
        isNull);
    expect(NfcPayload.tokenFromLink(Uri.parse('https://api.qazan.app/t/')),
        isNull);
  });
}
