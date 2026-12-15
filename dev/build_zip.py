#!/usr/bin/env python3
"""配布 zip を作る（0.1.358〜）。dev/ は入れない。
入れるもの = install_files.json に書いたファイル + install_files.json 自身。
（install_files.json は dev/・.git・backups・設定・.zip・.pyc を入れない決まりで作る。dev/build_install_list.py）
使い方: python3 dev/build_zip.py [出力の zip のパス] [アドオンのフォルダ]
  出力の初めは <アドオンのフォルダの 1 つ上>/astertrail-ui-<バージョン>.zip
zip の中は astertrail/ の下に並べる（更新・手で入れるどちらも同じ）。"""
import hashlib, json, os, subprocess, sys, zipfile

here = os.path.dirname(os.path.abspath(__file__))
root = os.path.abspath(sys.argv[2] if len(sys.argv) > 2 else os.path.join(here, '..'))

# 一覧を今のファイルから作り直す（版・ハッシュを合わせる）
subprocess.check_call([sys.executable, os.path.join(here, 'build_install_list.py'), root], stdout=subprocess.DEVNULL)
lst = json.load(open(os.path.join(root, 'install_files.json'), encoding='utf-8'))
version = lst['version']
out = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(root, '..', 'astertrail-ui-%s.zip' % version))

paths = sorted({f['path'] for f in lst['files']} | {'install_files.json'})
BAD_TOP = {'dev', '.git', 'backups', 'config', 'logs', 'temp', 'tmp', '__pycache__', 'cache'}
for p in paths:
    top = p.split('/')[0]
    if top in BAD_TOP or p.endswith(('.py', '.pyc', '.zip')):
        sys.exit('zip に入れてはいけないファイル: ' + p)

if os.path.exists(out):
    os.remove(out)
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for p in paths:
        info = zipfile.ZipInfo('astertrail/' + p, date_time=(2026, 1, 1, 0, 0, 0))
        info.compress_type = zipfile.ZIP_DEFLATED
        info.external_attr = 0o644 << 16
        with open(os.path.join(root, p), 'rb') as f:
            z.writestr(info, f.read())

h = hashlib.sha256(open(out, 'rb').read()).hexdigest()
print('zip: %s' % out)
print('version %s, %d files, %d bytes' % (version, len(paths) , os.path.getsize(out)))
print('sha256 %s' % h)
