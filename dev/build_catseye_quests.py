#!/usr/bin/env python3
"""CatsEye独自クエストのゲーム用データを作る（0.1.328〜、§21）。dev/build_data.py は使わない・呼ばない。

入力（読むだけ）:
  dev/catseye/sheet_raw_YYYYMMDD.json   シート「CatsEye独自クエスト一覧」（一覧・手順）を読んだ写し
  dev/catseye/quest_cmd_YYYYMMDD_raw.txt ゲームの `!quest` の返事（チャットの行）
  dev/catseye/lsb_zone_names.json        ゾーンの英語名→番号（LSB zone_settings）
  dev/catseye/item_ids.json              品の日本語名→番号（dev/build_catseye_items.py の出力）
  data/zones.json, data/guides/steps_v2.json, data/quests/*.json（既存の相手・地図の種類を見るだけ）
出力:
  data/quests/catseye.json        クエスト（1件＝ゲームの `!quest` の1件。連続クエストは1件にまとめる）
  data/guides/catseye_steps.json  手順（シートの手順の文。書いていないことは空のまま）
  data/manifest.json              区分「Catseye」とファイルを足す

決まり：クエスト・NPC・モンスター・オブジェクト・ゾーンの名前は英語のまま。
品は日本語の正式名だけ（0.1.332〜、t1034u。英語の（）と細かい性能は出さない）。日本語名が無いものだけ「English（日本語名未確認）」。
品の番号は dev/catseye/item_ids.json（dev/build_catseye_items.py が DAT から作る）で、確かめられたものだけ付ける。
シートに無いこと（座標など）は作らない。出典は画面に出さない（sources に残すだけ）。
"""
import json, os, re, sys, glob, collections

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
CE = os.path.join(ROOT, 'dev', 'catseye')
SHEET_DATE = sys.argv[1] if len(sys.argv) > 1 else '20261128'
SHEET_URL = 'https://docs.google.com/spreadsheets/d/1_nBn8GsN0YxcDz7Z0qjgJLLfHGpsaVxaBjFdhfC_gnw'
CHECKED = f'{SHEET_DATE[:4]}-{SHEET_DATE[4:6]}-{SHEET_DATE[6:]}'

def jload(p):
    with open(p, encoding='utf-8') as f:
        return json.load(f)

sheet = jload(os.path.join(CE, f'sheet_raw_{SHEET_DATE}.json'))
LIST = sheet['一覧'][0]
STEPS = sheet['手順'][0] + sheet['手順'][1][0:]
LH, SH = LIST[0], STEPS[0]
assert LH[3] == 'クエスト名' and SH[1] == 'クエスト名', 'シートの列が変わった'
LROWS = [r + [''] * (len(LH) - len(r)) for r in LIST[1:] if r and r[0].strip()]
SROWS = [r + [''] * (len(SH) - len(r)) for r in STEPS[1:] if r and r[0].strip() and r[0] != 'No']

# ---- !quest の返事 ----
GAME = {}   # 正規化した名前 -> (表示名, 手順数)
for line in open(os.path.join(CE, f'quest_cmd_{SHEET_DATE}_raw.txt'), encoding='utf-8'):
    m = re.search(r'\(9\) [◇◆] (.+) \((\d+)/(\d+)\)\s*$', line)
    if m:
        GAME[None] = None
        GAME.pop(None)
        name = m.group(1)
        GAME[re.sub(r'[^a-z0-9]', '', name.lower())] = (name, int(m.group(3)))

def norm(s):
    return re.sub(r'[^a-z0-9]', '', (s or '').lower())

# シートの名前 → ゲームの名前（シートの綴りちがい。設計 §21-1 の推測もここ）
GAME_ALIAS = {
    'Chasing Tails': 'Chasing Tales',            # Wiki の綴り。ゲームは Tales
    'Out of Stock': 'Stocked Up',                # 推測（§21-1）
    'X Marks the Spot': "'X' Marks the Spot",
}
# 前のクエスト（Prev）が無いのに、ほかの1件の後半とみなすもの（§21-1 の推測）
MERGE_INTO = {
    'X Marks the Spot II': 'X Marks the Spot',
}
# 所属国のものだけ出す（§21-1）
NATION_OF = {
    "A Crystal Prelude (San d'Oria)": 0,
    'A Crystal Prelude (Bastok)': 1,
    'A Crystal Prelude (Windurst)': 2,
}

# ---- ゾーン ----
LSB = jload(os.path.join(CE, 'lsb_zone_names.json'))['zones']
LSB_N = {norm(k.replace('_', ' ')): v for k, v in LSB.items()}
ZONE_ALIAS = {
    "north san d'oria": "Northern_San_dOria",
    "aht urghan whitegate": "Aht_Urhgan_Whitegate",
    "windurst waters (south)": "Windurst_Waters",
    "windurst waters (north)": "Windurst_Waters",
}
ZONES_JA = {z['zone_id']: z['zone_name'] for z in jload(os.path.join(ROOT, 'data', 'zones.json'))['zones']}

def zone_id_of(en):
    en = (en or '').strip()
    if not en:
        return None
    a = ZONE_ALIAS.get(en.lower())
    if a:
        return LSB.get(a)
    k = norm(re.sub(r'\(S\)', ' S', en))
    if k in LSB_N:
        return LSB_N[k]
    k2 = norm(re.sub(r'\s*\(S\)', '', en)) + 's'
    return LSB_N.get(k2)

# 既存の相手（同じ id は上書きしない）と、1枚地図のゾーン
EXIST_T = {}
SINGLE = set()
MULTI = set()
def scan_loc(loc):
    if not isinstance(loc, dict) or not loc.get('zone_id'):
        return
    k = (loc.get('map') or {}).get('kind')
    if k == 'single': SINGLE.add(loc['zone_id'])
    elif k == 'number': MULTI.add(loc['zone_id'])
for p in glob.glob(os.path.join(ROOT, 'data', 'quests', '*.json')) + glob.glob(os.path.join(ROOT, 'data', 'missions', '*.json')) + [os.path.join(ROOT, 'data', 'guides', 'steps_v2.json')]:
    if p.endswith('catseye.json'):
        continue
    doc = jload(p)
    for t in doc.get('targets', []):
        EXIST_T[t['id']] = t
        scan_loc(t.get('location'))
    for g in doc.get('guides', []):
        for s in g.get('steps', []):
            scan_loc(s.get('location'))
SINGLE -= MULTI

# data/maps.json（ゲームの地図一覧）で地図が1枚だけのゾーンは single と見てよい
FLOORS_N = collections.Counter(f['zone_id'] for f in jload(os.path.join(ROOT, 'data', 'maps.json'))['floors'])

def map_of(zid, n=None):
    if n:
        return {'kind': 'number', 'n': n}
    if zid in SINGLE or FLOORS_N.get(zid) == 1:
        return {'kind': 'single'}
    return {'kind': 'unknown'}

def grid_of(raw):
    m = re.match(r'\s*\(?([A-P]-\d{1,2})\)?', raw or '')
    if not m:
        return None, None
    mm = re.search(r'Map\s*(\d+)', raw or '', re.I)
    return m.group(1), (int(mm.group(1)) if mm else None)

def loc_of(zone_en, grid_raw=None):
    zid = zone_id_of(zone_en)
    if not zid:
        return None
    grid, mapn = grid_of(grid_raw)
    loc = {'zone_id': zid, 'zone_name': ZONES_JA.get(zid) or zone_en, 'grid': grid, 'map': map_of(zid, mapn)}
    return loc

# ---- 地図の場所の補い（0.1.330〜） ----
# dev/catseye/location_overrides.json：調べて確かめた分だけ（推測は入れない）。出典は各行の source に書く
OVR = jload(os.path.join(CE, 'location_overrides.json'))
# 手順の書き直し（0.1.333〜、t1036u/t1037u）：dev/catseye/step_rewrites.json。
# 1 手順 1 動作で、どこで・何を・誰に、を書く。調べて確かめた名前・場所だけ（出典は各クエストの sources_ja）
REWRITE = jload(os.path.join(CE, 'step_rewrites.json')) if os.path.exists(os.path.join(CE, 'step_rewrites.json')) else {'quests': {}}
SUBMAPS = {int(z): v for z, v in OVR.get('submaps', {}).items() if not z.startswith('_')}
ZONE_NAMES = sorted({k.replace('_', ' ') for k in LSB} | {k for k in ZONE_ALIAS}, key=len, reverse=True)
PROV = collections.Counter()
PROV_LIST = []

def _zone_pat(zn):
    # アポストロフィの有無・大文字小文字・[S]/(S) のちがいを許す
    base = re.sub(r'\s*[\[(]S[\])]$', '', zn)
    chars = [re.escape(c) if c != ' ' else r'\s+' for c in base.replace("'", '')]
    pat = "'?".join(chars)
    if base != zn:
        pat += r'\s*[\[(]S[\])]'
    return re.compile(pat, re.I)
ZONE_PATS = [(zn, _zone_pat(zn)) for zn in ZONE_NAMES]

# ゾーン名のすぐ後のマス目：「Zone (G-8)」「Zone の G-8」「Zone の Map #7 (F-11)」「Zone (South)、(K-8)」
GRID_AFTER_ZONE = re.compile(r'\s*(?:\((?:North|South|East|West)\)\s*[、,]?\s*)?(?:の\s*)?(?:[Mm]ap\s*[#\-]?\s*\d{1,2}\s*(?:の\s*)?)?\(?([A-P]-\d{1,2})\)?')

def zones_in_text(text):
    """文に出てくるゾーンの英語名（長いものから、重ならないように）→ [(位置, 名前, 番号, 終わりの位置)]"""
    out, used = [], []
    t = text or ''
    for zn, pat in ZONE_PATS:
        for m in pat.finditer(t):
            a, b = m.span()
            if any(not (b <= u0 or a >= u1) for u0, u1 in used):
                continue
            if b < len(t) and t[b].isalpha() and t[b].isascii():
                continue
            if a > 0 and t[a - 1].isalpha() and t[a - 1].isascii():
                continue
            zid = zone_id_of(zn)
            if zid:
                used.append((a, b)); out.append((a, zn, zid, b))
    out.sort()
    return out

def map_n_in_text(text, zid):
    """文に書いてある地図の番号（Map 2・Map #4・map 7・Map-5・2つ目のマップ・地図の名前）"""
    t = text or ''
    m = re.search(r'\b[Mm][Aa][Pp]\s*[#\-]?\s*(\d{1,2})\b', t)
    if m:
        return int(m.group(1)), 'text'
    # 「2つ目のマップ」は攻略の順番で、ゲームの地図番号と同じとは限らない（クロウラーの巣で食い違う）ので使わない
    for name, n in (SUBMAPS.get(zid) or {}).items():
        if name.startswith('_') or not isinstance(n, int):
            continue
        if name.lower() in t.lower():
            return n, 'submap'
    return None, None

TARGETS = {}
def target(kind, name, loc):
    """相手。座標はシートに無いので入れない（名前とゾーン、マス目だけ。同名の見分けは既存の決まりのまま）"""
    if not name or not loc:
        return None
    tid = f'{kind}.{loc["zone_id"]}.{re.sub(r"[^A-Za-z0-9]+", "_", name).strip("_")}'
    if tid in EXIST_T:
        return tid
    if tid not in TARGETS:
        TARGETS[tid] = {'id': tid, 'kind': kind, 'name_en': name, 'location': dict(loc), 'moves': kind == 'mob', 'same_name': False}
    return tid

# ---- 報酬 ----
ITEM_IDS = jload(os.path.join(CE, 'item_ids.json'))
ITEM_HITS = {}   # (kind, 番号) -> 日本語名（報告用）
REWARD_ITEM_JA = set()   # 報酬の品の日本語名（手順の文の「（English）」を外してよい名前）

def item_ref(ja, en=None):
    """日本語名（と英語名）→ ('item'|'key_item', 番号)。確かめられないものは None（推測しない）"""
    if not ja:
        return None
    # 「フリーズ U」「Enlight (Scroll) (75 WHM only)」のような書き足し（宝箱の出やすさ・注記）は外して引く
    ja2 = re.sub(r'\s+(?:U|R|VR)$', '', ja)
    if en:
        en = re.sub(r'\s+(?:U|R|VR)$', '', en)
        en = re.sub(r'\s*\((?!Scroll\))[^()]*\)$', '', en).strip()
    if ja2 != ja:
        return item_ref(ja2, en)
    m = ITEM_IDS['items'].get(ja)
    if m and ja != 'ギル':
        iid = m.get(en) if en else None
        if iid is None and en:
            iid = next((v for k, v in m.items() if norm(k) == norm(en)), None)
        if iid is not None:
            ITEM_HITS[('item', iid)] = ja
            return ('item', iid)
    k = ITEM_IDS['key_items'].get(ja)
    if k:
        kid = next(iter(set(k.values())))
        ITEM_HITS[('key_item', kid)] = ja
        return ('key_item', kid)
    return None

def add_ref(d, ref):
    if ref and ref[0] == 'item':
        d['item_id'] = ref[1]
    elif ref:
        d['key_item_id'] = ref[1]
    return d

_PAREN_EN = re.compile(r'（([A-Za-z][^（）]*)）')
def clean_items(text, terms):
    """手順の文の「草刈鎌（Sickle）」を「草刈鎌」にし、品の言葉（番号つき）を terms に足す。
    日本語名は「（」の直前の、いちばん長い確かめられた名前。確かめられないものは書いてあるまま"""
    if not text:
        return text
    out, pos = [], 0
    for m in _PAREN_EN.finditer(text):
        pre = text[:m.start()]
        en = m.group(1).strip()
        hit = None
        for k in range(min(len(pre), 30), 0, -1):
            ja = pre[-k:]
            if ja == 'ギル' and en.lower() == 'gil':
                hit = (ja, None); break
            ref = item_ref(ja, en)
            if ref:
                hit = (ja, ref); break
            if ja in REWARD_ITEM_JA:
                # 番号は確かめられないが、報酬の品として日本語名がある（CatsEye 独自の品など）
                hit = (ja, None); break
        out.append(text[pos:m.start()])
        if hit is None:
            out.append(m.group(0))
        elif hit[1]:
            ja, ref = hit
            if not any(t['name_ja'] == ja for t in terms):
                terms.append(add_ref({'kind': ref[0], 'name_ja': ja}, ref))
        pos = m.end()
    out.append(text[pos:])
    return ''.join(out)

def split_list(s):
    return [x.strip() for x in (s or '').split('／') if x.strip()]

# オーグメントの日本語（0.1.336〜、t1044u）。dev/make_catseye_augment_ja.py が作る表。無い・英語のままのものは英語の文
AUG_JA = {}
_aj = os.path.join(ROOT, 'dev', 'catseye', 'augment_ja.json')
if os.path.exists(_aj):
    with open(_aj, encoding='utf-8') as _f:
        AUG_JA = {k: v.get('ja') for k, v in json.load(_f).get('augments', {}).items() if v.get('ja')}
AUG_JA_USED = [0]

def augment_ja(rows):
    for rw in rows:
        en = rw.get('augment')
        if en and en in AUG_JA:
            rw['augment_en'] = en
            rw['augment'] = AUG_JA[en]
            AUG_JA_USED[0] += 1
    return rows

STAT_RE = re.compile(r'(\+|-)\s*\d|%|^\s*(HP|MP|STR|DEX|VIT|AGI|INT|MND|CHR|DMG|Pet)\b')
AUGMENTS = [0]

def rewards_of(r):
    en = split_list(r[23]); ja = split_list(r[24])
    kinds = split_list(r[34])
    out, ji, prev_item = [], 0, None
    ok = len(kinds) == len(en)
    if ok:
        # 種別が「説明」でも、前の品の HQ（「Seer's Crown +1」）は品として数える（日本語名の列にある）
        last_item = None
        for i, e in enumerate(en):
            if kinds[i] == 'アイテム':
                last_item = e
            elif kinds[i] == '効果・説明文' and last_item and re.fullmatch(re.escape(last_item) + r'\s*\+\d+', e):
                kinds[i] = 'アイテム'
    # 日本語名の数が品の数より少ないときは、後ろからそろえる（Goblin's Gambit：先頭の巻物だけ日本語名が無い）
    typed_n = sum(1 for k in kinds if k not in ('効果・説明文', '不明', '')) if ok else 0
    skip_ja = max(0, typed_n - len(ja)) if ja else 0
    pairwise = ok and len(ja) == len(en) and all(k == '効果・説明文' for k in kinds)
    if pairwise:
        # 説明だけの行で、日本語の列が同じ数あるもの（The Purse Strings）は、日本語の列の文をそのまま出す
        out = []
        for e, j in zip(en, ja):
            tail = os.path.commonprefix([e[::-1], j[::-1]])[::-1]
            if tail and tail.startswith(' ') and len(tail) < len(e):
                j = f'{j[:-len(tail)]}（{e[:-len(tail)]}）{tail}'
            out.append({'kind': 'note', 'name_ja': j})
        return out
    for i, e in enumerate(en):
        k = kinds[i] if ok else ''
        uses_ja = ok and k not in ('効果・説明文', '不明', '')
        j = None
        if uses_ja and skip_ja > 0:
            skip_ja -= 1
        elif uses_ja and ji < len(ja):
            j = ja[ji]; ji += 1
        if k == 'ギル':
            out.append({'kind': 'gil', 'name_ja': (j or e).replace(' ギル', 'ギル').replace(' Gil', 'ギル')})
            prev_item = None
            continue
        if not uses_ja:
            # 説明は英語のまま。装備の追加の性能だけの行は出さない
            if STAT_RE.search(e):
                # 細かい性能（「Subtle Blow+3, VIT+2」など）は報酬の行には出さない（0.1.332〜、t1034u）。
                # すぐ前の品のオーグメントとして持ち、品の吹き出しに「オーグメント」で出す（0.1.333〜、t1038u）。
                # シートに書いてある文だけ（推測しない）
                if prev_item is not None and prev_item.get('kind') == 'item':
                    prev_item['augment'] = (prev_item['augment'] + ', ' + e) if prev_item.get('augment') else e
                    AUGMENTS[0] += 1
                continue
            else:
                out.append({'kind': 'note', 'name_ja': e})
                prev_item = None
            continue
        cnt = ''
        m = re.search(r'\s*x\s*(\d+)\s*$', e)
        if m:
            cnt = f' x{m.group(1)}'
            e = e[:m.start()]
        if j:
            j = re.sub(r'\s*x\s*\d+\s*$', '', j)
        en_name = e
        if k == '魔法（トラスト）':
            en_name = re.sub(r'\s+trust$', '', e, flags=re.I)
        tail = ''
        if j:
            t2 = os.path.commonprefix([en_name[::-1], j[::-1]])[::-1]
            if t2 and t2.startswith(' ') and len(t2) < len(en_name) and len(t2) < len(j):
                tail, j, en_name = t2, j[:-len(t2)], en_name[:-len(t2)]
        # 日本語名だけ（英語の（）は付けない、0.1.332〜）。日本語名が無いものだけ英語名＋（日本語名未確認）
        has_ja = bool(j) and j != en_name and bool(re.search(r'[ぁ-んァ-ヶ一-龥]', j))
        name = (j + tail) if has_ja else None
        ref = None
        if has_ja and k != '魔法（トラスト）':
            ref = item_ref(name, en_name + tail) or item_ref(j, en_name)
        kind = 'item'
        if k == 'だいじなもの': kind = 'key_item'
        elif k == '魔法（トラスト）': kind = 'trust'
        if ref and ref[0] == 'key_item':
            kind = 'key_item'
        label = name if has_ja else f'{en_name + tail}（日本語名未確認）'
        if kind == 'trust':
            label = 'フェイス：' + label
        if has_ja and kind in ('item', 'key_item'):
            REWARD_ITEM_JA.add(name)
        rw = {'kind': kind, 'name_ja': label, 'name_en': en_name + tail}
        if cnt:
            rw['count'] = int(cnt.strip()[1:])
        add_ref(rw, ref)
        out.append(rw)
        prev_item = rw
    if ok and ji != len(ja):
        WARN.append(f'報酬の日本語名の数が合わない: {r[3]} ({ji}/{len(ja)})')
    if not ok and en:
        WARN.append(f'報酬の種別の数が合わない: {r[3]}')
        out = [{'kind': 'note', 'name_ja': x} for x in (ja or en)]
    return augment_ja(out)

WARN = []
AUG_PRE = AUGMENTS[0]
# 手順の文で、報酬の品の日本語名を先に知っておく（ほかのクエストの手順に出ることがある）。警告は本番の呼び出しで出す
for _r in LROWS:
    rewards_of(_r)
WARN.clear()
AUGMENTS[0] = 0
AUG_JA_USED[0] = 0

# ---- まとめる ----
by_name = {r[3]: r for r in LROWS}
def root_of(name, seen=()):
    r = by_name[name]
    if name in MERGE_INTO:
        return root_of(MERGE_INTO[name], seen + (name,))
    if r[27].strip() == '○' or name in GAME_ALIAS:
        return name
    prev = r[20].strip()
    if prev and prev in by_name and prev not in seen:
        # Prev の名前の大小文字ゆれ（The Earth Holds its Breath）にも合わせる
        return root_of(prev, seen + (name,))
    if prev:
        for k in by_name:
            if k.lower() == prev.lower():
                return root_of(k, seen + (name,))
    return name if name in NATION_OF else None

groups = collections.OrderedDict()
skipped = []
for r in LROWS:
    root = root_of(r[3])
    if root is None:
        skipped.append(r[3]); continue
    groups.setdefault(root, []).append(r)

def lv_of(s):
    m = re.match(r'\s*(\d+)', s or '')
    return int(m.group(1)) if m else None

FAME_JA = {'San d\'Oria': 'サンドリア', 'Bastok': 'バストゥーク', 'Windurst': 'ウィンダス', 'Jeuno': 'ジュノ',
           'Selbina': 'セルビナ・マウラ', 'Aht Urghan': 'アトルガン', 'Aht Urhgan': 'アトルガン', 'Norg': 'ノーグ'}

def lock_reasons_of(rows):
    head = rows[0]
    out = []
    lv = lv_of(head[16])
    if lv and lv > 1:
        out.append({'type': 'condition', 'text_ja': f'Lv{lv}以上'})
    for part in re.split(r'[／/]', head[18] or ''):
        m = re.match(r'\s*([A-Za-z\' ]+):\s*(\d+)', part)
        if m and int(m.group(2)) >= 2:
            area = FAME_JA.get(m.group(1).strip(), m.group(1).strip())
            out.append({'type': 'fame', 'text_ja': f'{area}の名声ランク{m.group(2)}以上'})
    prev = head[20].strip()
    if prev:
        out.append({'type': 'quest', 'text_ja': f'クエスト「{prev}」を終えている'})
    return out

REWRITTEN = {}   # qid -> (シートの手順数, 書き直した手順数)

def need_of(name, count):
    ref = item_ref_ja(name)
    n = {'kind': 'item', 'name_ja': name, 'name_en': None, 'count': int(count), 'item_id': None}
    if ref and ref[0] == 'key_item':
        n['kind'] = 'key_item'; n['key_item_id'] = ref[1]
    elif ref:
        n['item_id'] = ref[1]
    return n

def item_ref_ja(ja):
    """日本語名だけで引く（手順の「渡す品」。名前はぴったり同じものだけ）"""
    m = ITEM_IDS['items'].get(ja)
    if m and len(set(m.values())) == 1 and ja != 'ギル':
        iid = next(iter(m.values())); ITEM_HITS[('item', iid)] = ja
        return ('item', iid)
    k = ITEM_IDS['key_items'].get(ja)
    if k:
        kid = next(iter(set(k.values()))); ITEM_HITS[('key_item', kid)] = ja
        return ('key_item', kid)
    return None

def mark_items(text, terms):
    """書き直しの文の {品の日本語名} を名前だけにし、番号が分かれば品の言葉（アイコン・吹き出し）にする"""
    def rep(m):
        ja = m.group(1)
        ref = item_ref_ja(ja)
        if ref and not any(t['name_ja'] == ja for t in terms):
            terms.append(add_ref({'kind': ref[0], 'name_ja': ja}, ref))
        elif not ref:
            UNLINKED.add(ja)
        return ja
    return re.sub(r'\{([^{}]+)\}', rep, text or '')

UNLINKED = set()   # 書き直しの文で番号の付かなかった品（報告用）

def rewrite_steps(qid, rw, head, start_loc):
    """書き直した手順。場所（at）・相手（who）は書いてあるものだけ使う（文からの推し量りはしない）"""
    out = []
    known = {head[9].strip(): dict(start_loc)} if start_loc and head[9].strip() else {}
    for i, d in enumerate(rw['steps']):
        sid = f'{qid}#r{i + 1:02d}'
        loc = None
        if d.get('at'):
            parts = (d['at'].split('|') + ['', ''])[:3]
            loc = loc_of(parts[0], parts[1] or None)
            assert loc, f'ゾーン名が引けない: {qid} {d["at"]}'
            if parts[2]:
                loc['map'] = {'kind': 'number', 'n': int(parts[2])}
        kind, name = (d['who'].split(':', 1) if d.get('who') else (None, None))
        if kind and not loc and name in known:
            loc = dict(known[name])
        # 0.1.341〜：ゲーム内の /target で確かめた座標（pos=[x, y, z]、pos_source=出典）。書いてあるときだけ入れる
        if loc and d.get('pos'):
            px, py, pz = (float(v) for v in d['pos'])
            loc = dict(loc)
            loc['pos'] = {'x': px, 'y': py, 'z': pz}
        # 0.1.355〜（t1107u）：同じ相手の場所は、ゲームで確かめた座標（pos）がある手順なら、座標まで含めて覚え直す。
        # 前は最初の 1 回（発生の場所。MAP 未確認・座標なし）のまま、座標を入れる前に覚えていたので、
        # あとの手順（at の無い「戻って渡す」など）が MAP も座標も失っていた。座標の無い at では覚え直さない
        if kind and loc and (name not in known or (d.get('at') and d.get('pos'))):
            known[name] = dict(loc)
        tgt = target(kind, name, loc) if (kind and loc) else None
        if tgt and d.get('pos') and tgt in TARGETS:
            src = d.get('pos_source') or {}
            TARGETS[tgt]['location'] = dict(loc)
            TARGETS[tgt]['location_sources'] = [{'checked': '2026-11-28', 'name': src.get('via'), 'fact_ja': src.get('fact_ja')}]
        terms = []
        text = mark_items(d['t'], terms)
        note = mark_items(d.get('note') or '', terms) or None
        needs = [need_of(n, c) for n, c in d.get('trade', [])]
        out.append({
            # 品を渡す手順は通常のクエストと同じ「trade」（持っている数の確かめが出る）
            'id': sid, 'order': i + 1,
            'type': 'trade' if needs else {'mob': 'defeat', 'obj': 'examine', 'npc': 'talk'}.get(kind, 'go'),
            'target': tgt, 'location': loc, 'next_line_ja': text, 'text_ja': note, 'needs': needs,
            'item_terms': terms, 'next': [], 'migrated_from': [], 'text_status': 'catseye_rewrite', 'time_weather_ja': None,
        })
        # 0.1.346〜：この手順を終えたところでゲームが受注にする（「Quest Accepted」の行が出る）。書いてあるときだけ
        if d.get('accept'):
            out[-1]['accept_through'] = True
    return out

quests, guides = [], []
GAME_USED = set()
for root, rows in groups.items():
    head = rows[0]
    no = int(head[0])
    qid = f'quest.catseye.{no:03d}'
    gname = GAME_ALIAS.get(root, root)
    g = GAME.get(norm(gname))
    if g:
        gname = g[0]
        GAME_USED.add(norm(gname))
    else:
        WARN.append(f'!quest に名前がない: {root}')
    modes = {'ace': head[5].strip() == '○', 'cw': head[6].strip() == '○', 'wew': head[7].strip() == '○'}
    start_loc = loc_of(head[10], head[12])
    so = OVR.get('start', {}).get(qid)
    if start_loc and so:
        if so.get('map'):
            start_loc['map'] = {'kind': 'number', 'n': so['map']}
        if so.get('grid'):
            start_loc['grid'] = so['grid']
    start_t = target('npc', head[9].strip(), start_loc) if start_loc else None
    rewards = []
    for r in rows:
        rewards += rewards_of(r)
    rep = 'yes' if head[22].strip() == '可' else ('no' if head[22].strip() == '不可' else None)
    q = {
        'id': qid, 'kind': 'quest', 'category': 'catseye', 'name_en': gname, 'game_ref': None,
        'repeatable': rep, 'rewards': rewards, 'lock_reasons': lock_reasons_of(rows),
        'start': {'target': start_t} if start_t else {},
        'catseye': {'modes': modes, 'game_name': gname, 'game_steps': g[1] if g else None,
                    'parts': [r[3] for r in rows]},
        'sources': [{'checked': CHECKED, 'url': SHEET_URL, 'via': 'sheet'}] + [
            {'checked': CHECKED, 'url': r[31], 'via': 'BG Wiki'} for r in rows if r[31].strip()],
        'steps': [],
    }
    if root in NATION_OF:
        q['catseye']['nation'] = NATION_OF[root]
    if not start_t:
        q['start_place_ja'] = None
    quests.append(q)
    # 手順
    steps, order = [], 0
    rw = REWRITE['quests'].get(root)
    if rw:
        steps = rewrite_steps(qid, rw, head, start_loc)
        for i, st in enumerate(steps[:-1]):
            st['next'] = [steps[i + 1]['id']]
        guides.append({'quest': qid, 'source': {'checked': CHECKED, 'url': SHEET_URL, 'via': 'sheet+rewrite'}, 'steps': steps})
        REWRITTEN[qid] = (sum(1 for s in SROWS if s[1] in [r[3] for r in rows]), len(steps))
        continue
    ctx = {'zone_id': start_loc['zone_id'], 'zone_name': start_loc['zone_name']} if start_loc else None
    ctx_map = (start_loc['zone_id'], start_loc['map']['n']) if start_loc and start_loc['map'].get('kind') == 'number' else None
    known_who = {head[9].strip(): dict(start_loc)} if start_loc and head[9].strip() else {}
    prev_loc, prev_kind, prev_nz = None, None, 0
    for pi, r in enumerate(rows):
        srows = [s for s in SROWS if s[1] == r[3]]
        srows.sort(key=lambda s: int(s[2] or 0))
        for si, s in enumerate(srows):
            order += 1
            sid = f'{qid}#g{order:02d}'
            zone_en = s[8].strip()
            single_zone = zone_en and not re.search(r'[、,]', zone_en)
            npc, obj, mob = s[5].strip(), s[6].strip(), s[7].strip()
            who_kind, who = (('mob', mob) if mob else ('obj', obj) if obj else ('npc', npc) if npc else (None, None))
            if who and re.search(r'[、,]', who):
                who_kind, who = None, None
            text_all = s[3] + ' ' + s[4]
            grid1 = s[9].strip() if s[9].strip() and not re.search(r'[、,]', s[9]) else None
            loc, prov = None, None
            zs_txt = zones_in_text(s[3])
            returning = bool(re.search(r'戻', s[3]))
            if single_zone and who_kind == 'npc' and who in known_who and known_who[who]['zone_id'] != zone_id_of(zone_en):
                # 「X に話しかけると Zone へ行くよう言われる」：シートのゾーン欄は行き先。話す相手は前に出た場所のまま
                loc, prov = dict(known_who[who]), 'same_target'
            elif single_zone:
                loc, prov = loc_of(zone_en, grid1), 'sheet'
            elif zone_en:
                # ゾーンが2つ以上：文の「ゾーン名 (G-n)」「ゾーン名 の G-n」で、マス目の付いたゾーンを選ぶ
                for _, zn, zid, e in zs_txt:
                    m = GRID_AFTER_ZONE.match(s[3][e:])
                    if m:
                        loc, prov = loc_of(zn, m.group(1)), 'text'
                        break
            else:
                if returning and npc and npc in known_who and not obj:
                    who_kind, who = 'npc', npc
                    loc, prov = dict(known_who[npc]), 'same_target'
                elif who and who in known_who:
                    loc, prov = dict(known_who[who]), 'same_target'
                elif obj and obj in known_who and not re.search(r'[、,]', obj):
                    # 「NMを倒したら X をもう一度調べる」：前に出た X と同じ場所
                    who_kind, who = 'obj', obj
                    loc, prov = dict(known_who[obj]), 'same_target'
                elif who_kind == 'npc' and not zs_txt and prev_loc and prev_loc.get('grid') and prev_kind is None and prev_nz == 1:
                    # 「Zone の Map #7 (F-11) へ行く」の次の「Razhud に話しかける」：その場所にいる
                    loc, prov = dict(prev_loc), 'context_talk'
                else:
                    hit = None
                    for _, zn, zid, e in zs_txt:
                        m = GRID_AFTER_ZONE.match(s[3][e:])
                        if m:
                            hit = (zn, m.group(1)); break
                        if re.match(r'\s*(?:の[^。]{0,12})?(へ|に入|に戻|で)', s[3][e:]) and not returning:
                            hit = (zn, grid1); break
                    if hit:
                        loc, prov = loc_of(hit[0], hit[1]), 'text'
                    elif not zs_txt and prev_loc and grid1 and (prev_kind != 'npc' or map_n_in_text(s[3], prev_loc['zone_id'])[1] == 'submap'):
                        loc = {'zone_id': prev_loc['zone_id'], 'zone_name': prev_loc['zone_name'], 'grid': grid1,
                               'map': map_of(prev_loc['zone_id'])}
                        prov = 'context'
                    elif not zs_txt and prev_loc and prev_kind != 'npc' and prev_loc.get('grid') and who_kind == 'mob' and re.search(r'わ[くか]', s[3]):
                        loc, prov = dict(prev_loc), 'context_spawn'
            if loc and loc['map']['kind'] == 'unknown':
                # 地図の番号は手順の文から。注記（s[4]）は同じゾーンの名前が書いてあるときだけ（別の物の Map #1 を拾わない）
                n, how = map_n_in_text(s[3], loc['zone_id'])
                if not n and any(z == loc['zone_id'] for _, _, z, _ in zones_in_text(s[4])):
                    n, how = map_n_in_text(s[4], loc['zone_id'])
                if n:
                    loc['map'] = {'kind': 'number', 'n': n}
                elif '同じマップ' in s[3] and ctx_map and ctx_map[0] == loc['zone_id']:
                    loc['map'] = {'kind': 'number', 'n': ctx_map[1]}
            ov = OVR.get('steps', {}).get(sid)
            if ov and ov.get('clear'):
                loc, prov, who_kind, who = None, 'override', None, None
            elif ov:
                if ov.get('zone'):
                    loc = loc_of(ov['zone'], ov.get('grid')); prov = 'override'
                if loc and ov.get('grid'):
                    loc['grid'] = ov['grid']
                if loc and ov.get('map'):
                    loc['map'] = {'kind': 'number', 'n': ov['map']}; prov = prov or 'override'
                if ov.get('target'):
                    who_kind, who = ov['target']['kind'], ov['target']['name']
            prev_loc = dict(loc) if loc else None
            prev_nz = len({z for _, _, z, _ in zs_txt})
            prev_kind = who_kind   # 前の手順が「町の人に話す」なら、その場所は次の手順の場所にしない（行き先は別のゾーンのことが多い）
            if loc:
                ctx = {'zone_id': loc['zone_id'], 'zone_name': loc['zone_name']}
                if loc['map'].get('kind') == 'number':
                    ctx_map = (loc['zone_id'], loc['map']['n'])
                if who and who not in known_who:
                    known_who[who] = dict(loc)
            PROV[prov or 'none'] += 1
            PROV_LIST.append((sid, prov, loc and loc['map'].get('kind'), loc and loc['map'].get('n'), loc and loc['zone_id'], loc and loc.get('grid'), who))
            tgt = target(who_kind, who, loc) if (who_kind and loc) else None
            item_terms = []
            text = clean_items(s[3].strip(), item_terms)
            note = clean_items(s[4].strip(), item_terms) or None
            if pi > 0 and si == 0:
                text = f'【{r[3]}】' + text
            typ = {'mob': 'defeat', 'obj': 'examine', 'npc': 'talk'}.get(who_kind, 'go')
            st = {
                'id': sid, 'order': order, 'type': typ, 'target': tgt, 'location': loc,
                'next_line_ja': text, 'text_ja': note, 'needs': [], 'item_terms': item_terms, 'next': [],
                'migrated_from': [], 'text_status': 'catseye_sheet', 'time_weather_ja': None,
            }
            steps.append(st)
    for i, st in enumerate(steps[:-1]):
        st['next'] = [steps[i + 1]['id']]
    if steps:
        guides.append({'quest': qid, 'source': {'checked': CHECKED, 'url': SHEET_URL, 'via': 'sheet'}, 'steps': steps})
    else:
        WARN.append(f'手順なし: {root}')

for k, (n, c) in GAME.items():
    if k not in GAME_USED:
        WARN.append(f'!quest にあってシートに無い（今回は入れない）: {n}')

qdoc = {'data_schema': 1, 'note_ja': 'CatsEye独自クエスト（dev/build_catseye_quests.py が作る）。',
        'quests': quests, 'targets': sorted(TARGETS.values(), key=lambda t: t['id'])}
gdoc = {'data_kind': 'guides', 'data_schema': 1, 'guide_version': 1,
        'note_ja': 'CatsEye独自クエストの手順。シートの文のまま（書いていないことは空）。', 'guides': guides, 'targets': []}
with open(os.path.join(ROOT, 'data', 'quests', 'catseye.json'), 'w', encoding='utf-8') as f:
    json.dump(qdoc, f, ensure_ascii=False, indent=1, sort_keys=True); f.write('\n')
with open(os.path.join(ROOT, 'data', 'guides', 'catseye_steps.json'), 'w', encoding='utf-8') as f:
    json.dump(gdoc, f, ensure_ascii=False, indent=1, sort_keys=True); f.write('\n')

# manifest
mp = os.path.join(ROOT, 'data', 'manifest.json')
man = jload(mp)
if not any(c['id'] == 'catseye' for c in man['categories']):
    man['categories'].append({'id': 'catseye', 'label_en': 'Catseye', 'label_ja': 'Catseye'})
for rel in ('quests/catseye.json', 'guides/catseye_steps.json'):
    if rel not in man['files']:
        man['files'].append(rel)
with open(mp, 'w', encoding='utf-8') as f:
    json.dump(man, f, ensure_ascii=False, indent=2, sort_keys=True); f.write('\n')

n_ace = sum(1 for q in quests if q['catseye']['modes']['ace'] and q['catseye'].get('nation', 1) == 1)
print(f'quests {len(quests)}  steps {sum(len(g["steps"]) for g in guides)}  targets {len(TARGETS)}  ACE+Bastok {n_ace}')
print('skipped:', skipped)
for w in WARN:
    print('WARN', w)
print('番号なしの品:', sorted(UNLINKED))
print('オーグメント付きの報酬:', AUGMENTS[0], '件')
print('オーグメントを日本語にした報酬:', AUG_JA_USED[0], '件（表', len(AUG_JA), '）')
_unused = sorted(set(REWRITE.get('quests', {})) - {k for k in REWRITE.get('quests', {}) if k in groups})
if _unused:
    print('警告：使われていない書き直し:', _unused)
print('書き直したクエスト:', len(REWRITTEN), '手順', sum(a for a, b in REWRITTEN.values()), '→', sum(b for a, b in REWRITTEN.values()))
print('品の番号:', len([k for k in ITEM_HITS if k[0] == 'item']), '件 / だいじなもの:', len([k for k in ITEM_HITS if k[0] == 'key_item']), '件')
