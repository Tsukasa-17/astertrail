#!/usr/bin/env python3
"""CatsEye のオーグメントの文を日本語にする表を作る（0.1.336〜、t1044u）。

dev/build_data.py とは別。data/quests/catseye.json の augment（シートの英語の文）を読み、
dev/catseye/augment_ja.json（英語の文 → 日本語の文）を書く。build_catseye_quests.py がこれを読む。

言葉は確かめたものだけ：
- 公式の日本語名のファイル（Tsukasa さん、jp-official-names-2026-11-28.txt の augments・job_traits 節）
- FF11用語辞典（wiki.ffo.jp）の装備の性能の書き方（「命中+5」「攻+5」「ヒーリングHP+3」「ペット:」）
確かめられない言葉はそのまま英語で残す（推測しない）。
"""
import json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NAMES = sys.argv[1] if len(sys.argv) > 1 else '/workspace/astertrail-notes/jp-official-names-2026-11-28.txt'

# 英語の言葉（シートの書き方のゆれも） → （公式ファイルの英語, 節）
TERMS = {
    'Accuracy': ('Accuracy', 'augments'), 'ACC': ('Accuracy', 'augments'),
    'Attack': ('Attack', 'augments'), 'ATT': ('Attack', 'augments'),
    'Evasion': ('Evasion', 'augments'), 'DEF': ('DEF', 'augments'),
    'Ranged Attack': ('Rng. Atk.', 'augments'), 'Rng.Atk.': ('Rng. Atk.', 'augments'),
    'Ranged Accuracy': ('Rng. Acc.', 'augments'),
    'Magic Accuracy': ('Mag. Acc.', 'augments'),
    'Crit hit rate': ('Critical hit rate', 'augments'),
    'HP recovered while healing': ('HP recovered while healing', 'augments'),
    'MP recovered while healing': ('MP recovered while healing', 'augments'),
    'Spell interruption rate down': ('Spell interruption rate down', 'augments'),
    'Hand-to-hand skill': ('Hand-to-Hand skill', 'augments'),
    'Katana skill': ('Katana skill', 'augments'),
    'Great Katana skill': ('Great Katana skill', 'augments'),
    'Subtle Blow': ('Subtle Blow', 'job_traits'),
    'Zanshin': ('Zanshin', 'job_traits'),
    'Counter': ('Counter', 'job_traits'),
    'Conserve MP': ('Conserve MP', 'job_traits'),
}
# 日本語の画面でも同じ書き方（wiki.ffo.jp の性能欄：「HP+10 DEX+3 MND+3」）
SAME = {'HP', 'MP', 'STR', 'DEX', 'VIT', 'AGI', 'INT', 'MND', 'CHR'}
PET_EN, PET_SEC = 'Pet:', 'augments'

def load_names(path):
    sec, out = None, {}
    with open(path, encoding='utf-8') as f:
        for line in f:
            line = line.rstrip('\n')
            m = re.match(r'#=====\s*(\S+)\s*=====', line)
            if m:
                sec = m.group(1); continue
            if '\t' not in line or not sec:
                continue
            en, ja = line.split('\t', 1)
            out.setdefault((sec, en.strip()), ja.strip())   # 節の中の最初の行
    return out

NAMES_MAP = load_names(NAMES)

def ja_of(term):
    if term in SAME:
        return term
    t = TERMS.get(term)
    if not t:
        return None
    return NAMES_MAP.get((t[1], t[0]))

# 一つの性能：言葉と値（「Subtle Blow+3」「MP +5」「Spell interruption rate down 8%」「Crit hit rate+2%」）
PIECE = re.compile(r'\s*(?P<pet>Pet:\s*)?(?P<term>"?[A-Za-z][A-Za-z.\- ]*?"?)\s*(?P<val>[+\-]\s*\d+%?|\d+%)(?=[\s,]|$)')

def translate(text):
    """戻り値: (日本語の文, 英語のまま残った言葉の一覧)。全部わからない形の文は (None, [文])"""
    pos, parts, left = 0, [], []
    s = text.strip()
    while pos < len(s):
        m = PIECE.match(s, pos)
        if not m:
            return None, [s[pos:].strip()]
        term = m.group('term').strip().strip('"')
        val = re.sub(r'\s+', '', m.group('val'))
        ja = ja_of(term)
        pet = ''
        if m.group('pet'):
            pj = NAMES_MAP.get((PET_SEC, PET_EN))
            pet = pj if (pj and ja) else 'Pet: '
        if ja:
            parts.append(f'{pet}{ja}{val}')
        else:
            left.append(term)
            parts.append(m.group(0).strip())
        pos = m.end()
        while pos < len(s) and s[pos] in ', ':
            pos += 1
    return ' '.join(parts), left

def main():
    d = json.load(open(os.path.join(ROOT, 'data', 'quests', 'catseye.json'), encoding='utf-8'))
    augs = []
    def walk(o):
        if isinstance(o, dict):
            a = o.get('augment_en') or o.get('augment')
            if a and o.get('kind') == 'item':
                augs.append(a)
            for v in o.values(): walk(v)
        elif isinstance(o, list):
            for v in o: walk(v)
    walk(d)
    table, left_all, full = {}, {}, 0
    for a in sorted(set(augs)):
        ja, left = translate(a)
        if ja and not left:
            full += 1
        for t in left:
            left_all[t] = left_all.get(t, 0) + 1
        table[a] = {'ja': ja if (ja and ja != a) else None, 'english_left': left}
    doc = {
        '_note': 'make_catseye_augment_ja.py が作る。CatsEye のオーグメントの英語の文 → 日本語。'
                 '言葉は公式の日本語名のファイル（augments・job_traits 節）と FF11用語辞典の書き方から。確かめられない言葉は英語のまま',
        'source_file': os.path.basename(NAMES),
        'terms': {k: {'ja': ja_of(k), 'from': v[1] + ':' + v[0]} for k, v in sorted(TERMS.items())},
        'augments': table,
    }
    with open(os.path.join(ROOT, 'dev', 'catseye', 'augment_ja.json'), 'w', encoding='utf-8') as f:
        json.dump(doc, f, ensure_ascii=False, indent=1, sort_keys=True); f.write('\n')
    print('オーグメントの文:', len(table), '全部日本語:', full)
    print('英語のまま:', left_all)
    for k, v in doc['terms'].items():
        if not v['ja']:
            print('見つからない言葉:', k)

if __name__ == '__main__':
    main()
