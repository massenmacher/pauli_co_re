#!/usr/bin/env python3
"""Generate missing native Flutter scaffolds; preserve the supplied Dart code."""
from pathlib import Path
import plistlib, shutil, subprocess, tempfile, xml.etree.ElementTree as ET
root = Path(__file__).resolve().parents[1]
flutter = shutil.which('flutter') or shutil.which('flutter.bat')
if not flutter:
    raise SystemExit('Flutter SDK fehlt: https://docs.flutter.dev/get-started/install')
with tempfile.TemporaryDirectory() as temp:
    project = Path(temp)/'pure_wiegensteuerung'
    subprocess.run([flutter,'create','--no-pub','--platforms=android,ios','--org','org.purecommunity',str(project)],check=True)
    for platform in ['android','ios']:
        if not (root/platform).exists():
            shutil.copytree(project/platform,root/platform)
    for name in ['.metadata','.gitignore']:
        if not (root/name).exists() and (project/name).exists():
            shutil.copy2(project/name,root/name)
ns='http://schemas.android.com/apk/res/android'
ET.register_namespace('android',ns)
manifest=root/'android/app/src/main/AndroidManifest.xml'
tree=ET.parse(manifest); top=tree.getroot()
permissions=[('BLUETOOTH',{'maxSdkVersion':'30'}),('BLUETOOTH_ADMIN',{'maxSdkVersion':'30'}),('ACCESS_FINE_LOCATION',{'maxSdkVersion':'30'}),('BLUETOOTH_SCAN',{'usesPermissionFlags':'neverForLocation'}),('BLUETOOTH_CONNECT',{})]
for name, attrs in permissions:
    name='android.permission.'+name
    node=next((x for x in top.findall('uses-permission') if x.get(f'{{{ns}}}name')==name),None)
    if node is None:
        node=ET.Element('uses-permission'); top.insert(0,node)
    node.set(f'{{{ns}}}name',name)
    for k,v in attrs.items(): node.set(f'{{{ns}}}{k}',v)
app=top.find('application'); app.set(f'{{{ns}}}label','Pure Wiegensteuerung')
ET.indent(tree,space='    '); tree.write(manifest,encoding='utf-8',xml_declaration=True)
plist=root/'ios/Runner/Info.plist'
with plist.open('rb') as f: info=plistlib.load(f)
info['NSBluetoothAlwaysUsageDescription']='Bluetooth wird für die lokale Diagnose des Pure-Motors verwendet.'
info['NSBluetoothPeripheralUsageDescription']=info['NSBluetoothAlwaysUsageDescription']
info['CFBundleDisplayName']='Pure Wiege'
with plist.open('wb') as f: plistlib.dump(info,f,sort_keys=False)
subprocess.run([flutter,'pub','get'],cwd=root,check=True)
print('Plattformdateien erstellt. Nächste Schritte: flutter analyze; flutter test; flutter run')
