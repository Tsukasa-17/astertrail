#!/usr/bin/env python3
"""CatsEye独自クエストの品の名前を、ゲームの品の番号に結ぶ（0.1.332〜、t1034u）。dev/build_data.py は使わない・呼ばない。

元にするもの（読むだけ）:
  - ゲームの日本語 DAT（dev/build_item_refs.py と同じ。CatsEye の上書き DAT 55547〜55551 も入る）
  - dev/catseye/sheet_raw_YYYYMMDD.json（シートの写し）
使い方：python3 dev/build_catseye_items.py <DAT を「番号.DAT」の名前で置いたフォルダ> <LSB の sql/item_basic.sql> [YYYYMMDD]
拾う名前：シートの文で「（」の直前に来る日本語の名前（「草刈鎌（Sickle）」）と、報酬の日本語名の列の名前。
結び方：DAT の名前と「ちょうど同じ文字列」で番号が 1 つだけ、かつ品はシートの英語名が LSB のその番号の名前と同じときだけ（推測しない）。
  （「テルリストグローブ（Tellurist Gloves）」の後ろの「グローブ」のような取りちがいは、英語名の確かめで落ちる）
出力：dev/catseye/item_ids.json（{ "items": { "草刈鎌": { "Sickle": 16404 } }, "key_items": { ... } }）
"""
import json, os, re, sys, collections

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'dev'))
import build_item_refs as bir  # noqa: E402  DAT の読み方は同じものを使う


def uniq(m):
    by = collections.defaultdict(set)
    for i, n in m.items():
        n = (n or '').strip()
        if n:
            by[n].add(i)
    return {n: next(iter(ids)) for n, ids in by.items() if len(ids) == 1}


JA_RE = re.compile(r'[ぁ-んァ-ヶ一-龥]')


def lsb_names(path):
    out = {}
    pat = re.compile(r"INSERT INTO `item_basic` VALUES \((\d+),\d+,'((?:[^'\\]|\\.)*)','((?:[^'\\]|\\.)*)'")
    with open(path, encoding='utf-8') as f:
        for m in pat.finditer(f.read()):
            out[int(m.group(1))] = (m.group(2), m.group(3))
    return out


def norm(s):
    return re.sub(r'[^a-z0-9]', '', (s or '').lower())


def en_ok(en, lsb):
    """シートの英語名が、LSB のその番号の名前と同じか（巻物の「(Scroll)」・「remnant of a ～」の長い名前も同じとみなす）"""
    if not lsb:
        return False
    e = norm(re.sub(r'\s*\((?:scroll)\)\s*$', '', en, flags=re.I))
    return bool(e) and (e in (norm(lsb[0]), norm(lsb[1])) or (len(e) >= 6 and norm(lsb[0]).endswith(e)))


def main():
    dat, lsb_path = sys.argv[1], sys.argv[2]
    date = sys.argv[3] if len(sys.argv) > 3 else '20261128'
    items = {}
    for f in bir.ITEM_FILES:
        for i, n in bir.item_names(os.path.join(dat, f + '.DAT')).items():
            items.setdefault(i, n)
    keys = bir.key_item_names(os.path.join(dat, bir.KEY_ITEM_FILE + '.DAT'))
    iu, ku = uniq(items), uniq(keys)
    lsb = lsb_names(lsb_path)
    with open(os.path.join(ROOT, 'dev', 'catseye', f'sheet_raw_{date}.json'), encoding='utf-8') as f:
        sheet = json.load(f)
    texts = []
    def walk(x):
        if isinstance(x, str): texts.append(x)
        elif isinstance(x, list):
            for y in x: walk(y)
        elif isinstance(x, dict):
            for y in x.values(): walk(y)
    walk(sheet)
    cands = set()   # (日本語名の候補, 英語名)
    for t in texts:
        for m in re.finditer(r'（([A-Za-z][^（）]*)）', t):
            pre = t[:m.start()]
            for k in range(1, min(len(pre), 30) + 1):
                cands.add((pre[-k:], m.group(1).strip()))
    # 報酬の列（英語名・日本語名）は、同じ行の組み合わせを全部候補にする（確かめで落とす）
    for r in sheet['一覧'][0][1:]:
        if len(r) > 24:
            en = [re.sub(r'\s*x\s*\d+\s*$', '', x.strip()) for x in r[23].split('／') if x.strip()]
            ja = [re.sub(r'\s*x\s*\d+\s*$', '', x.strip()) for x in r[24].split('／') if x.strip()]
            for e in en:
                for j in ja:
                    cands.add((j, e))
    # 「フリーズ U」「Enlight (Scroll) (75 WHM only)」の書き足しを外した形も候補にする
    for j, e in list(cands):
        j2 = re.sub(r'\s+(?:U|R|VR)$', '', j)
        e2 = re.sub(r'\s+(?:U|R|VR)$', '', e)
        e2 = re.sub(r'\s*\((?!Scroll\))[^()]*\)$', '', e2).strip()
        cands.add((j2, e2))
    pairs_i, pairs_k = {}, {}
    for j, e in sorted(cands):
        if not JA_RE.search(j):
            continue
        if j in iu and en_ok(e, lsb.get(iu[j])):
            pairs_i.setdefault(j, {})[e] = iu[j]
        elif j in ku and j != 'だいじなもの':
            pairs_k.setdefault(j, {})[e] = ku[j]
    # 手順の書き直し（0.1.333〜）dev/catseye/step_rewrites.json の {日本語名} と渡す品の名前。
    # 日本語の Wiki・DAT から書いた名前なので英語名はない。DAT で番号が 1 つだけに決まる名前だけ結ぶ（"_dat_only"）
    rw_path = os.path.join(ROOT, 'dev', 'catseye', 'step_rewrites.json')
    rw_names = set()
    if os.path.exists(rw_path):
        with open(rw_path, encoding='utf-8') as f:
            rw = json.load(f)
        for qv in rw.get('quests', {}).values():
            for st in qv.get('steps', []):
                for fld in ('t', 'note'):
                    rw_names.update(re.findall(r'\{([^{}]+)\}', st.get(fld) or ''))
                for tr in st.get('trade') or []:
                    rw_names.add(tr[0])
    rw_added = []
    for j in sorted(rw_names):
        if j in pairs_i or j in pairs_k or not JA_RE.search(j):
            continue
        if j in iu and j not in ku:
            pairs_i[j] = {'_dat_only': iu[j]}; rw_added.append(j)
        elif j in ku and j not in iu:
            pairs_k[j] = {'_dat_only': ku[j]}; rw_added.append(j)
    out = {
        'source': 'ゲームの日本語 DAT（品 ' + ', '.join(bir.ITEM_FILES) + ' / だいじなもの ' + bir.KEY_ITEM_FILE +
                  '）・LSB item_basic.sql（英語名の確かめ）・シートの写し sheet_raw_' + date + '.json',
        'rule': '日本語名が DAT の番号 1 つだけに決まり、品はシートの英語名が LSB のその番号の名前と同じときだけ（推測しない）。'
                '手順の書き直しの名前（"_dat_only"）は、DAT で番号 1 つだけに決まるときだけ',
        'items': pairs_i,
        'key_items': pairs_k,
    }
    with open(os.path.join(ROOT, 'dev', 'catseye', 'item_ids.json'), 'w', encoding='utf-8') as f:
        json.dump(out, f, ensure_ascii=False, indent=1, sort_keys=True); f.write('\n')
    print('items', len(pairs_i), 'key_items', len(pairs_k), '書き直しから足した名前', len(rw_added))


if __name__ == '__main__':
    main()
