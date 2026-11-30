import json,re
from pathlib import Path
root=Path(__file__).resolve().parents[1]
e=json.loads((root/'analyse/nrf_read_evidence.json').read_text())
p=(root/'lib/protocol.dart').read_text(); m=(root/'lib/main.dart').read_text()
assert len(e['groups'])==5
fields=[f for g in e['groups'] for f in g['fields']]; assert len(fields)==10
for g in e['groups']:
 for f in g['fields']:
  key = 'errorState' if f['key'] == 'shutdown' else f['key']
  assert f"'{key}': ('{g['service']}', '{f['uuid']}'" in p
assert all(o['uuid'] in {f['uuid'] for f in fields} for o in e['observations'])
assert not re.search(r'\.(writeDescriptor|createBond|requestMtu)\s*\(',m)
assert len(re.findall(r'\.write\s*\(',m)) == 2
assert "!['rgb', 'brightness'].contains(key)" in m
assert 'c.write(bytes, withoutResponse: false, timeout: 5)' in m
assert "['battery', 'charging', 'running', 'errorState', 'swing']" in m
assert 'entry.value.read(timeout: 5)' in m
assert 'subscribeToServicesChanged: false' in m
assert "!['running', 'remaining', 'swing'].contains(key)" in m
assert "readMotorValue(epoch, 'errorState') != '0'" in m
assert 'bool pollingEnabled = false' in m
assert "fault != '0'" in m
print(f'PASS: 5 Services, 10 Characteristics, {len(e["observations"])} Log-Beobachtungen; LED- und Motor-Schreibpfade sowie Notify-Allowlist vorhanden (nur strukturell).')
print('Nicht geprüft: Dart-Kompilierung, Plugin, Hardware, Sicherheitsverhalten.')
