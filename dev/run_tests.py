#!/usr/bin/env python3
"""開発用テスト。LuaJIT 2.1（lupa）で dev/tests/*.lua を順に動かす。ゲームには不要。"""
import glob, os, sys, tempfile, shutil
import lupa.luajit21 as lj

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))

# テストが使う zip の見本（/tmp は消えることがあるので、毎回作る。0.1.358〜）
import subprocess, zipfile
def make_fixtures():
    d = '/tmp/at282'
    os.makedirs(d, exist_ok=True)
    with zipfile.ZipFile(d + '/sample.zip', 'w') as z:
        i = zipfile.ZipInfo('astertrail/stored.txt', date_time=(2026, 1, 1, 0, 0, 0))
        i.compress_type = zipfile.ZIP_STORED
        z.writestr(i, 'STOREME-OK')
        i = zipfile.ZipInfo('astertrail/astertrail.lua', date_time=(2026, 1, 1, 0, 0, 0))
        i.compress_type = zipfile.ZIP_DEFLATED
        z.writestr(i, "addon.version = '0.1.282'\n" + '-- pad\n' * 50)
        i = zipfile.ZipInfo('astertrail/src/app.lua', date_time=(2026, 1, 1, 0, 0, 0))
        i.compress_type = zipfile.ZIP_DEFLATED
        z.writestr(i, "VERSION = '0.1.282'\n" + '-- pad\n' * 50)
    with zipfile.ZipFile(d + '/evil.zip', 'w') as z:
        z.writestr(zipfile.ZipInfo('astertrail/../evil.txt', date_time=(2026, 1, 1, 0, 0, 0)), 'EVIL')
    # 配布 zip（dev/ なし）。test_358 が更新の流れで使う
    os.makedirs('/tmp/at358', exist_ok=True)
    subprocess.check_call([sys.executable, os.path.join(ROOT, 'dev', 'build_zip.py'), '/tmp/at358/release.zip'],
                          stdout=subprocess.DEVNULL)
make_fixtures()

failed = 0
for path in sorted(glob.glob(os.path.join(ROOT, 'dev', 'tests', 'test_*.lua'))):
    if len(sys.argv) > 1 and not any(a in os.path.basename(path) for a in sys.argv[1:]):
        continue
    tmp = tempfile.mkdtemp(prefix='astertrail_')
    L = lj.LuaRuntime(unpack_returned_tuples=True)
    g = L.globals()
    g.ROOT = ROOT
    g.TMP = tmp
    L.execute("package.path = ROOT .. '/?.lua;' .. ROOT .. '/dev/tests/?.lua;' .. package.path")
    name = os.path.basename(path)
    try:
        L.execute(open(path, encoding='utf-8').read())
        n = L.eval('(T_PASSED or 0)')
        print(f'ok   {name} ({n} checks)')
    except Exception as e:
        failed += 1
        print(f'FAIL {name}: {e}')
    shutil.rmtree(tmp, ignore_errors=True)
sys.exit(1 if failed else 0)
