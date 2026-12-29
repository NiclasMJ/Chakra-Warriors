"""Chakra Warriors Launcher derlemesi: launcher/Launcher.cs -> launcher/bin/ChakraWarriorsLauncher.exe

    python tools/build_launcher.py

SABİT DOSYA: antivirüs onayı dosyanın kendisine verilir, her derleme yeni dosya sayılır. Bu yüzden launcher/sabit/ içindeki exe
kaynak (Launcher.cs, görseller, simge) değişmedikçe aynen kullanılır; değişince yeniden derlenip yeni sabit dosya olur
(o zaman antivirüs firmalarına yeniden bildirmek gerekir). launcher/sabit/ git'e girer: herkes aynı dosyayı yayınlar.

Windows'un kendi .NET Framework 4 derleyicisi (csc.exe, C# 5) kullanılır: oyuncuda ek kurulum gerekmez (Windows 10/11'de hazır).
Arka plan (launcher/bg.jpg) exe'ye gömülür; simge launcher/icon.ico. make_zip.py exe'yi zip'e koyar, github_release.py ayrıca yükler.
"""
import hashlib, os, shutil, subprocess, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
L = os.path.join(ROOT, 'launcher')
FW = r'C:\Windows\Microsoft.NET\Framework64\v4.0.30319'
csc = os.path.join(FW, 'csc.exe')
os.makedirs(os.path.join(L, 'bin'), exist_ok=True)
out = os.path.join(L, 'bin', 'ChakraWarriorsLauncher.exe')
PIN = os.path.join(L, 'sabit')
pin_exe = os.path.join(PIN, 'ChakraWarriorsLauncher.exe')
pin_key = os.path.join(PIN, 'kaynak.txt')   # 1. satır kaynak özeti, 2. satır exe özeti


def _md5(p, text=False):
    b = open(p, 'rb').read()
    return hashlib.md5(b.replace(b'\r\n', b'\n') if text else b).hexdigest()   # satır sonu bilgisayara göre değişir


def _src_key():
    fs = ['Launcher.cs', 'icon.ico', 'bg.jpg', 'scroll_roller.png', 'shuriken.png', 'hitai_plate.png']
    return hashlib.md5(''.join(f + _md5(os.path.join(L, f), f.endswith('.cs')) for f in fs).encode()).hexdigest()


key = _src_key()
if os.path.exists(pin_exe) and os.path.exists(pin_key):
    k = open(pin_key).read().split()
    if k and k[0] == key:
        if len(k) < 2 or _md5(pin_exe) != k[1]:
            sys.exit('Sabit launcher bozulmuş / değiştirilmiş: git ile geri al (launcher/sabit)')
        shutil.copyfile(pin_exe, out)
        print('OK -> sabit launcher kullanıldı', os.path.getsize(out) // 1024, 'KB')
        sys.exit(0)
refs = ['System.dll', 'System.Core.dll', 'System.Drawing.dll', 'System.Windows.Forms.dll', 'System.Web.Extensions.dll',
        'System.IO.Compression.dll', 'System.IO.Compression.FileSystem.dll']
cmd = [csc, '/nologo', '/target:winexe', '/optimize+', '/platform:anycpu', '/codepage:65001', '/utf8output',
       '/out:' + out, '/win32icon:' + os.path.join(L, 'icon.ico'), '/resource:' + os.path.join(L, 'bg.jpg') + ',bg.jpg',
       '/resource:' + os.path.join(L, 'scroll_roller.png') + ',scroll_roller.png', '/resource:' + os.path.join(L, 'shuriken.png') + ',shuriken.png', '/resource:' + os.path.join(L, 'hitai_plate.png') + ',hitai_plate.png']   # Blender'da çizilen arayüz parçaları (plan/blender/assets/ui_kit.py)
cmd += ['/r:' + os.path.join(FW, r) for r in refs]
ver = open(os.path.join(ROOT, 'VERSION')).read().strip() + '.0'
vcs = os.path.join(L, 'bin', 'Version.cs')   # exe özellikleri: yayıncı + sürüm (oyununki build.py)
open(vcs, 'w', encoding='utf-8').write(
    'using System.Reflection;\n[assembly: AssemblyCompany("Chakra Warriors")]\n[assembly: AssemblyCopyright("Chakra Warriors")]\n'
    '[assembly: AssemblyVersion("%s")]\n[assembly: AssemblyFileVersion("%s")]\n' % (ver, ver))
cmd += [os.path.join(L, 'Launcher.cs'), vcs]
r = subprocess.run(cmd, capture_output=True, text=True, encoding='utf-8', errors='replace')
print((r.stdout + r.stderr).strip())
if r.returncode != 0 or not os.path.exists(out):
    sys.exit('Launcher derlenemedi')
print('OK ->', out, os.path.getsize(out) // 1024, 'KB')
os.makedirs(PIN, exist_ok=True)
shutil.copyfile(out, pin_exe)
open(pin_key, 'w', newline='\n').write(key + '\n' + _md5(out) + '\n')
print('UYARI: launcher kaynağı değişti, YENİ sabit dosya oluştu: antivirüs firmalarına yeniden bildirilmeli')
