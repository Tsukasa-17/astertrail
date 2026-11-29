-- 0.1.339：詳細の報酬の下のオーグメント（0.1.338）を戻し、手順の中の品の吹き出しにオーグメントを出す（どの道も同じ）。
-- 詳細（SF）の OBJECTIVE と REWARD/LOCATION の境目をドラッグで動かせる（割合を設定に覚える）
require('fake_env')
local app = require('src.app')
eq(app.VERSION, '1.1.356', 'version')
local CT = require('src.ui.colored_text')
local item_tip = require('src.ui.item_tip')
local book = require('src.ui.book')
local book_sf = require('src.ui.book_sf')
local settings = require('src.core.settings')
local json = require('src.lib.json')
local data_mod = require('src.core.data')
local D = data_mod.load(posix_fs(), ROOT .. '/data/')

-- 1) 0.1.338 の報酬の下の塊は無い
local function src(p) local f = io.open(ROOT .. '/' .. p); local s = f:read('*a'); f:close(); return s end
check(not src('src/ui/detail.lua'):find('draw_augment_block', 1, true), 'classic detail reverted')
check(not src('src/ui/book_sf.lua'):find('draw_augment_block', 1, true), 'SF detail reverted')
eq(item_tip.draw_augment_block, nil, 'block helper removed')

-- 2) 手順の文の品（大地の脚絆を受け取る）に、そのクエストの報酬のオーグメント
local q = D:quest('quest.catseye.090')
check(q ~= nil, 'soil quest')
local terms = CT.quest_terms(D, q)
local leg, thread
for _, tm in ipairs(terms) do
    if tm.s == '大地の脚絆' then leg = tm end
    if tm.s == '木綿糸' then thread = tm end
end
check(leg and leg.augment == 'モクシャ+3 STR+2', 'step item term has the augment')
check(thread and thread.augment == nil, 'need item (not a reward) has none')
local s20
for _, s in ipairs(q.steps) do if s.id == 'quest.catseye.090#r20' then s20 = s end end
check(s20 ~= nil, 'step 20')
local piece
for _, sp in ipairs(CT.spans(s20.next_line_ja, terms)) do if sp.text == '大地の脚絆' then piece = sp end end
check(piece and piece.augment == 'モクシャ+3 STR+2', 'span carries the augment')
local need = item_tip.need_from_piece(piece)
eq(need.augment, 'モクシャ+3 STR+2', 'tooltip need has the augment')
local lines = item_tip.lines(nil, need)
local head, body
for _, ln in ipairs(lines) do
    if ln.augment_head then head = ln.text end
    if ln.augment then body = ln.text end
end
eq(head, '【オーグメント】', 'tooltip header'); eq(body, 'モクシャ+3 STR+2', 'tooltip body')
-- 報酬の道もそのまま
local rw
for _, r in ipairs(q.rewards) do if r.name_en == 'Soil Kyahan' then rw = r end end
eq(CT.reward_ids(rw).augment, 'モクシャ+3 STR+2', 'reward path same text')
-- ほかのクエストの同じ名前には付けない（同じクエストの報酬だけ）
local other = { rewards = {}, steps = { { id = 'x#1', item_terms = { { item_id = 12970, kind = 'item', name_ja = '大地の脚絆' } } } } }
local ot = CT.quest_terms(D, other)
eq(ot[1] and ot[1].augment, nil, 'not borrowed from another quest')
-- 手順を描く三つ（トラッカー・クラシック詳細・SF）はどれも quest_terms を使う
check(src('src/ui/tracker.lua'):find('CT.quest_terms(D, q)', 1, true), 'tracker uses quest_terms')
check(src('src/ui/detail.lua'):find('CT.quest_terms(D, q)', 1, true), 'classic detail uses quest_terms')
check(src('src/ui/book_sf.lua'):find('CT.quest_terms(D, q)', 1, true), 'SF uses quest_terms')

-- 3) 境目
local S = settings.defaults()
eq(book.detail_split_of(S), nil, 'default: auto')
check(book.set_detail_split(S, 0.9), 'set'); eq(book.detail_split_of(S), 0.85, 'clamped high')
book.set_detail_split(S, 0.05); eq(book.detail_split_of(S), 0.15, 'clamped low')
local sh, bh = book.detail_split_heights(0.5, 513, 13, 36, 80)
eq(sh, 250, 'half steps'); eq(bh, 250, 'half bottom')
sh, bh = book.detail_split_heights(0.15, 513, 13, 36, 80); eq(sh, 75, 'min ratio')
sh, bh = book.detail_split_heights(0.85, 300, 13, 36, 80); eq(bh, 80, 'bottom keeps its minimum')
eq(book.detail_split_heights(0.5, 100, 13, 36, 80), nil, 'too small: auto')
-- 保存の往復
local m = settings.merge(json.decode(json.encode({ book = { detail_split = 0.4 } })))
eq(m.book.detail_split, 0.4, 'saved split kept')
eq(settings.merge({ book = { detail_split = 3 } }).book.detail_split, 0.85, 'saved split clamped')
eq(settings.merge({}).book.detail_split, nil, 'no split saved: auto')

-- ドラッグ：横線から下へ 50px
local mouse = { x = 100, y = 300 }
local down, active, dbl = false, false, false
local cur = { x = 10, y = 330 }
local fake = setmetatable({
    GetCursorScreenPos = function () return cur.x, cur.y end,
    SetCursorScreenPos = function (p) cur.x, cur.y = p[1], p[2] end,
    GetContentRegionAvail = function () return 500, 200 end,
    InvisibleButton = function () return false end,
    IsItemHovered = function () return true end,
    IsItemActive = function () return active end,
    IsMouseDown = function () return down end,
    IsMouseDoubleClicked = function () return dbl end,
    GetMousePos = function () return mouse.x, mouse.y end,
    SetMouseCursor = function (c) fake_cursor = c end,
    GetWindowDrawList = function () return nil end,
}, { __index = function () return function () end end })
local dirty = 0
local ui = { imgui = fake, mark_settings_dirty = function () dirty = dirty + 1 end }
local S2 = settings.defaults()
local o = { x = 10, y = 300, steps_top = 100, rest = 413, gap = 13, min_steps = 36, min_bot = 80 }
-- 押した瞬間（手順の高さ 200 のまま）
down, active = true, true
book_sf.detail_divider(ui, S2, o)
eq(book.detail_split_of(S2), 0.5, 'grab keeps the current split (200/400)')
mouse.y = 350
book_sf.detail_divider(ui, S2, o)
eq(book.detail_split_of(S2), 0.625, 'dragged down 50px')
check(dirty >= 1, 'settings saved through the normal save')
eq(cur.y, 330, 'cursor put back after the hit area')
eq(fake_cursor, 3, 'resize NS cursor')
-- 離す
down, active = false, false
book_sf.detail_divider(ui, S2, o)
-- ダブルクリックで自動に戻す
dbl = true
book_sf.detail_divider(ui, S2, o)
eq(book.detail_split_of(S2), nil, 'double click: auto again')
