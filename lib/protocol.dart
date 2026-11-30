// Static evidence from original APK; not a verified command map.
const uuidCandidates = <String>{
  '04eb84ff-a86d-4695-92e5-588701d83ed5',
  '24f76ad3-2ad6-4d70-bb93-9d7fd5f691c9',
  '3b886a9a-e55b-4b8a-8710-5c657371412f',
  '5244aab8-b4a5-48c6-838d-fd447247e3b8',
  '5bee211b-fd32-4c89-975d-1a6c02f3437c',
  '600441c1-fd6a-40a8-ba02-8acd479d0fc1',
  'b206b37f-e7ab-4e5b-abd3-ad608f84b7f6',
  'b2ecc691-88af-46c5-8979-c3883fc2283e',
  'c1a8fbf1-bbcb-4de8-ac90-a2584b0ef284',
  'c4156a37-244b-4bd9-8720-ef152e0d2a1a',
  'd7c0dd24-ff2c-4736-a6fa-ce9687593542',
  'd9c6087f-d536-4d38-bfd7-6bba43d52161',
  'dd4254fd-cd9d-4a82-b16d-93934f35a6e3',
 };
String normalizeUuid(String uuid) {
  final s = uuid.toLowerCase();
  if (s.length == 4) return '0000$s-0000-1000-8000-00805f9b34fb';
  if (s.length == 8) return '$s-0000-1000-8000-00805f9b34fb';
  return s;
}
bool isCandidate(String uuid) => uuidCandidates.contains(normalizeUuid(uuid));
const originalFunctions = [
  'swingLevelCharacteristic', 'timerLevelCharacteristic',
  'runStateCharacteristic', 'batteryLevelCharacteristic',
  'errorStateCharacteristic', 'rgbColorCharacteristic',
  'rgbBrightnessCharacteristic', 'rgbRainbowCharacteristic',
];

// Observed read mapping, not a validated write protocol.
const fields = <String, (String, String, String)>{
  'battery': ('5bee211b-fd32-4c89-975d-1a6c02f3437c', 'b2ecc691-88af-46c5-8979-c3883fc2283e', 'Akkustand'),
  'charging': ('5bee211b-fd32-4c89-975d-1a6c02f3437c', 'c804b020-9d55-44c7-b1ef-469bbd0042ec', 'Versorgung beim Einschalten'),
  'running': ('c1a8fbf1-bbcb-4de8-ac90-a2584b0ef284', 'b206b37f-e7ab-4e5b-abd3-ad608f84b7f6', 'Motoraktivität'),
  'errorState': ('c1a8fbf1-bbcb-4de8-ac90-a2584b0ef284', 'dd4254fd-cd9d-4a82-b16d-93934f35a6e3', 'Fehlerstatus'),
  'remaining': ('3b886a9a-e55b-4b8a-8710-5c657371412f', '04eb84ff-a86d-4695-92e5-588701d83ed5', 'Restlaufzeit'),
  'total': ('3b886a9a-e55b-4b8a-8710-5c657371412f', 'ca1b497a-fa83-4810-be34-d217001e307f', 'Gesamtlaufzeit'),
  'swing': ('d7c0dd24-ff2c-4736-a6fa-ce9687593542', '600441c1-fd6a-40a8-ba02-8acd479d0fc1', 'Schwingstärke'),
  'rgb': ('c4156a37-244b-4bd9-8720-ef152e0d2a1a', '24f76ad3-2ad6-4d70-bb93-9d7fd5f691c9', 'RGB'),
  'brightness': ('c4156a37-244b-4bd9-8720-ef152e0d2a1a', '5244aab8-b4a5-48c6-838d-fd447247e3b8', 'Helligkeit'),
  'extra': ('c4156a37-244b-4bd9-8720-ef152e0d2a1a', 'a4feaf2d-f0ae-4598-aa82-3f7c860e38a9', 'Unbekannte Beleuchtung'),
};
String? decodeValue(String key, List<int> bytes) {
  if (bytes.isEmpty || bytes.length > 32 || bytes.any((b) => b < 32 || b > 126)) return null;
  final value = String.fromCharCodes(bytes);
  if (key == 'rgb') {
    final parts = value.split(',');
    if (parts.length != 3 || parts.any((p) => !RegExp(r'^\d{1,3}$').hasMatch(p) || int.parse(p) > 255)) return null;
    return value;
  }
  if (!RegExp(r'^\d{1,9}$').hasMatch(value)) return null;
  final n = int.parse(value);
  if ((key == 'battery' || key == 'brightness') && n > 100) return null;
  if ((key == 'running' || key == 'charging' || key == 'errorState') && value != '0' && value != '1') return null;
  return value;
}
