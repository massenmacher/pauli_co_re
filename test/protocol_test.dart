import 'package:flutter_test/flutter_test.dart';
import 'package:pure_wiegensteuerung/protocol.dart';
void main() {
  test('APK UUID candidates are distinct, not verified commands', () {
    expect(uuidCandidates.length, 13);
    expect(isCandidate('DD4254FD-CD9D-4A82-B16D-93934F35A6E3'), isTrue);
    expect(isCandidate('2902'), isFalse);
    expect(isCandidate('180f'), isFalse);
  });
  test('normalizes Bluetooth SIG UUIDs', () {
    expect(normalizeUuid('180F'), '0000180f-0000-1000-8000-00805f9b34fb');
    expect(normalizeUuid('0000180F'), '0000180f-0000-1000-8000-00805f9b34fb');
  });
  test('observed read values and malformed data', () {
    expect(fields.length, 10);
    expect(decodeValue('rgb', '141,80,80'.codeUnits), '141,80,80');
    expect(decodeValue('rgb', '256,0,0'.codeUnits), isNull);
    expect(decodeValue('brightness', '47'.codeUnits), '47');
    expect(decodeValue('battery', '101'.codeUnits), isNull);
    expect(decodeValue('running', '2'.codeUnits), isNull);
    expect(fields['errorState']!.$2, 'dd4254fd-cd9d-4a82-b16d-93934f35a6e3');
    expect(decodeValue('errorState', '0'.codeUnits), '0');
    expect(decodeValue('errorState', '1'.codeUnits), '1');
    expect(decodeValue('errorState', '2'.codeUnits), isNull);
    expect(decodeValue('errorState', '00'.codeUnits), isNull);
    expect(decodeValue('errorState', []), isNull);
    expect(decodeValue('remaining', '788'.codeUnits), '788');
    expect(decodeValue('remaining', [255]), isNull);
  });
}
