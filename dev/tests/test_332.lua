-- 0.1.332：CatsEye の品は日本語名だけ（英語の（）・細かい性能を出さない）。番号が確かめられた品は、
-- 通常のクエストと同じく名前の横にアイコン・吹き出し（報酬と手順の文の両方）
require('fake_env')
local app = require('src.app')
eq(app.VERSION, '1.1.357', 'version')
local theme = require('src.ui.theme')
local CT = require('src.ui.colored_text')
local labels = require('src.ui.labels')
local item_tip = require('src.ui.item_tip')

dofile(ROOT .. '/astertrail.lua')
FAKE.events.load()
FAKE.player = { name = 'T332', zone = 230, tidx = 5, status = 0 }
frames(1)
local S = app._settings()
local D = app._data()

-- データ：報酬は日本語名だけ・番号つき・性能なし
local q = D:quest('quest.catseye.090')
check(q ~= nil, 'catseye quest 090')
local hachi
for _, r in ipairs(q.rewards or {}) do
    if r.name_en == 'Soil Hachimaki' then hachi = r end
    check(not tostring(r.name_ja):find('（Soil', 1, true), 'no English in reward ' .. tostring(r.name_ja))
    check(not tostring(r.name_ja):find('Subtle Blow', 1, true), 'no stats in reward ' .. tostring(r.name_ja))
end
check(hachi ~= nil, 'Soil Hachimaki reward')
eq(hachi.name_ja, '大地の鉢巻', 'JP name only')
eq(hachi.item_id, 12458, 'item id from DAT')

-- 個数は名前の外（言葉は名前だけ）
eq(labels.reward(function (k, p) return p and p.name or k end, { kind = 'item', name_ja = '草刈鎌', count = 12 }), '草刈鎌 x12', 'count after name')

-- 手順の文：「草刈鎌（Sickle）」は「草刈鎌」に。言葉に番号がつく
-- 0.1.333：手順は書き直し（#rNN）になった
local st = D:step('quest.catseye.049#r01')
check(st ~= nil, 'step 049#r01')
check(not st.next_line_ja:find('（Sickle）', 1, true), 'English dropped in step text')
check(st.next_line_ja:find('草刈鎌', 1, true) ~= nil, 'JP item stays in step text')
local terms = CT.step_terms(D, st)
local found
for _, x in ipairs(terms) do if x.s == '草刈鎌' then found = x end end
check(found ~= nil and found.kind == 'item', 'step item term')
eq(found and found.item_id, 1020, 'step item term has id (icon / tooltip)')
check(#(st.needs or {}) == 0, 'item_terms do not become needs (no possession check)')

-- 日本語名が無い品だけ英語名＋（日本語名未確認）。だいじなものは key_item_id
local f = io.open(ROOT .. '/data/quests/catseye.json', 'r'); local raw = f:read('*a'); f:close()
check(raw:find('（日本語名未確認）', 1, true) ~= nil, 'unknown JP names keep the English + mark')
check(raw:find('"key_item_id"', 1, true) ~= nil, 'key items carry key_item_id')
-- 0.1.333：性能は報酬の行には出さず、品の吹き出しのオーグメント（augment の欄）だけに持つ
check(not raw:find('"name_ja": "Subtle Blow', 1, true), 'no stats as reward lines')

-- 画面：本（SF）の詳細で、報酬と手順の品のアイコンを引く
local asked = {}
local old_tex = item_tip.icon_texture
item_tip.icon_texture = function (id) if id then asked[id] = true end return id and 'tex' or nil end
S.look = 'sf'; theme.set_look('sf'); S.book.tab = 'quest'
app.close_all(); app.open_window('book'); frame(); frame()
if app.select_in_book then pcall(app.select_in_book, 'quest.catseye.090', true) end
frames(3)
check(asked[12458], 'reward icon drawn for 大地の鉢巻')
item_tip.icon_texture = old_tex

-- コード：報酬の言葉に番号を渡す（SF・クラシック）
for _, p in ipairs({ '/src/ui/book_sf.lua', '/src/ui/detail.lua' }) do
    local h = io.open(ROOT .. p, 'r'); local src = h:read('*a'); h:close()
    check(src:find('CT.reward_ids(r,', 1, true) ~= nil, p .. ' passes reward ids')
end
