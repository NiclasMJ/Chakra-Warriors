"""Arkadaşa gönderilecek zip: Oyun/ChakraWarriors.exe + README.txt -> ChakraWarriors_v<VERSION>.zip (kök klasör). "güncelle" sonrası çalıştır."""
import os, subprocess, sys, zipfile
import parts_zip
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)
v = open('VERSION').read().strip()
out = 'ChakraWarriors_v%s.zip' % v
subprocess.run([sys.executable, os.path.join('tools', 'build_launcher.py')], check=True)
# C++ hızlandırma eklentisi exe'nin içine gömülemez, Godot onu exe'nin yanında arar: zip'e girmezse oyun yavaş betik yoluna düşer
dlls = ['cw_native.windows.template_release.x86_64.dll']
for d in dlls:
    if not os.path.exists(os.path.join('Oyun', d)):
        sys.exit('ZIP YAPILMADI: Oyun/%s yok (önce python build.py main)' % d)
readme = open(os.path.join('tools', 'oku_beni.txt'), encoding='utf-8').read().replace('{v}', v)
# launcher (tools/build_launcher.py) + kurulu sürüm: zip'ten kuranın launcher'ı sürümü bilir, sonrakileri kendisi indirir
files = [('ChakraWarriors.exe', 'Oyun/ChakraWarriors.exe')] + [(d, 'Oyun/' + d) for d in dlls] + [
    ('ChakraWarriorsLauncher.exe', 'launcher/bin/ChakraWarriorsLauncher.exe'),
    ('version.txt', ('v' + v).encode()),
    ('README.txt', readme.replace('\n', '\r\n').encode('utf-8-sig'))]
# parçalı zip: güncelleyen oyuncu yalnız değişen parçaları indirir (parts_zip.py); .parts dosyası sürüme ayrıca yüklenir
parts = parts_zip.write(out, files)
open(out[:-4] + '.parts', 'wb').write(parts)
mb = os.path.getsize(out) / 1048576
print(out, int(mb), 'MB', 'bozuk' if zipfile.ZipFile(out).testzip() else 'OK', '| parça listesi', len(parts) // 1024, 'KB')
if mb > 1950:
    print('UYARI: GitHub dosya sınırı 2048 MB, kalan pay %d MB' % (2048 - mb))
