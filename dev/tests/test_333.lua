-- 0.1.333：CatsEye の手順をすべて書き直し（1 手順 1 動作・どこで・誰に）。品を渡す手順は通常のクエストと同じ
-- 「必要な品」（持っている数の確かめ）にする。報酬のオーグメントは品の吹き出しに「オーグメント」で出す
require('fake_env')
local app = require('src.app')
eq(app.VERSION, '1.1.357', 'version')
local CT = require('src.ui.colored_text')
local item_tip = require('src.ui.item_tip')
local poss = require('src.core.possession')
local data_mod = require('src.core.data')
local json = require('src.lib.json')

local D = data_mod.load(posix_fs(), ROOT .. '/data/')

-- 書き直しの資料（出典つき）
local f = io.open(ROOT .. '/dev/catseye/step_rewrites.json', 'r'); local raw = f:read('*a'); f:close()
local RW = json.decode(raw)
local nq = 0
for _, v in pairs(RW.quests) do
    nq = nq + 1
    check(type(v.sources_ja) == 'string' and v.sources_ja ~= '', 'sources for every quest')
end
check(nq >= 80, 'all quests rewritten: ' .. nq)

-- Horutoto Hakken：欠片ごとに Gan-Ban に戻る・鍵の戦い・Gate of Earth・Renovio のトレード
local q = D:quest('quest.catseye.090')
check(q ~= nil, 'Horutoto Hakken')
local steps = q.steps or {}
check(#steps >= 20, 'Horutoto has the missing steps: ' .. #steps)
local back = 0
for _, s in ipairs(steps) do
    check(s.text_status == 'catseye_rewrite', 'rewritten ' .. s.id)
    if s.target == 'npc.192.Gan_Ban' and s.type == 'talk' then back = back + 1 end
end
check(back >= 5, 'return to Gan-Ban between pieces: ' .. back)
local gate
for _, s in ipairs(steps) do if s.target == 'obj.192.Switch' then gate = s end end
check(gate ~= nil and gate.location.grid == 'I-7' and gate.location.map.n == 4, 'Switch inside Gate of Earth I-7 map 4 (0.1.342)')
local hachi
for _, s in ipairs(steps) do
    if s.type == 'trade' and s.next_line_ja:find('大地の鉢巻', 1, true) then hachi = s end
end
check(hachi ~= nil, 'Renovio trade step for 大地の鉢巻')
eq(#hachi.needs, 1, 'one need')
eq(hachi.needs[1].name_ja, '亜麻糸', 'linen thread JP'); eq(hachi.needs[1].count, 2, 'x2'); eq(hachi.needs[1].item_id, 819, 'id 819')
eq(hachi.location.zone_id, 248, 'Selbina'); eq(hachi.location.grid, 'H-9', 'H-9')

-- 持っている数：通常のクエストと同じ決まり（読めていない入れ物は空にしない・テンポラリは数えない）
local all = {}
for _, cid in ipairs(poss.CONTAINERS) do all[cid] = {} end
all[0] = { [819] = 1 }; all[3] = { [819] = 5 }
eq(poss.need_state({ containers = all }, hachi.needs[1]).state, 'short', 'temporary not counted')
all[1] = { [819] = 1 }
eq(poss.need_state({ containers = all }, hachi.needs[1]).state, 'enough', 'bag + safe')
local part = { [0] = { [819] = 1 } }
eq(poss.need_state({ containers = part }, hachi.needs[1]).state, 'short', 'partial read')
local s2 = poss.need_state({ containers = part }, hachi.needs[1])
check(s2.unknown ~= false, 'unread containers not treated as empty')

-- Empty Handed：Steel Teeth へのトレードは必要な品（DAT の名前「輝かしき記憶の残滓」）
local eh
for _, qq in ipairs(D.quests or {}) do if qq.name_en == 'Empty Handed' then eh = qq end end
if not eh then
    for _, qq in pairs(D.quest_by_id or {}) do if qq.name_en == 'Empty Handed' then eh = qq end end
end
if eh then
    local hit
    for _, s in ipairs(eh.steps) do
        for _, n in ipairs(s.needs or {}) do if n.name_ja == '輝かしき記憶の残滓' then hit = n end end
    end
    check(hit ~= nil and hit.item_id == 1610 and hit.count == 2, 'Startling Memory need')
end

-- オーグメント：報酬の行は日本語名だけ。吹き出しに「オーグメント」
local rw
for _, r in ipairs(q.rewards) do if r.name_en == 'Soil Hachimaki' then rw = r end end
eq(rw.name_ja, '大地の鉢巻', 'reward JP only')
eq(rw.augment, 'モクシャ+3 VIT+2', 'augment from the sheet (ja, 0.1.336)'); eq(rw.augment_en, 'Subtle Blow+3, VIT+2', 'english kept')
local ex = CT.reward_ids(rw, { copy_text = rw.name_ja })
eq(ex.augment, rw.augment, 'augment passed to the term')
local terms = CT.add({}, rw.name_ja, 'item', ex)
local spans = CT.spans(rw.name_ja, terms)
local piece
for _, sp in ipairs(spans) do if sp.item_id == 12458 then piece = sp end end
check(piece ~= nil and piece.augment == rw.augment, 'augment on the piece')
local need = item_tip.need_from_piece(piece)
eq(need.augment, rw.augment, 'augment on the tooltip need')
local lines = item_tip.lines(nil, { kind = 'item', id = 12458, name = '大地の鉢巻', augment = need.augment })
local aug, head, head_i, aug_i
for i, ln in ipairs(lines) do
    if ln.augment then aug = ln.text; aug_i = i end
    if ln.augment_head then head = ln.text; head_i = i end
end
eq(head, '【オーグメント】', 'augment header')
eq(aug, 'モクシャ+3 VIT+2', 'tooltip augment line')
check(head_i and aug_i and head_i + 1 == aug_i, 'header right above the augment')
-- 色はほかの行（品の琥珀色・差し色）と違う緑
local theme = require('src.ui.theme')
local function same(a, b) return math.abs(a[1] - b[1]) < 0.01 and math.abs(a[2] - b[2]) < 0.01 and math.abs(a[3] - b[3]) < 0.01 end
for _, nm in ipairs({ 'text', 'muted', 'accent', 'item', 'heading' }) do
    check(not same(item_tip.AUGMENT_COLOR, theme.col(nm)), 'augment color differs from ' .. nm)
    check(not same(item_tip.AUGMENT_HEAD_COLOR, theme.col(nm)), 'augment header color differs from ' .. nm)
end
-- 描くとき：区切り線・見出し・本文がその色で出る
local drawn = {}
local fake = { SetTooltip = function () end, Separator = function () drawn[#drawn + 1] = 'sep' end,
    TextColored = function (c, t) drawn[#drawn + 1] = { c = c, t = t } end,
    TextWrapped = function (t) drawn[#drawn + 1] = { t = t } end,
    BeginTooltip = function () return true end, EndTooltip = function () end,
    PushTextWrapPos = function () end, PopTextWrapPos = function () end }
local old_tc = theme.TextColored
theme.TextColored = function (_, c, t) drawn[#drawn + 1] = { c = c, t = t } end
pcall(item_tip.draw, { imgui = setmetatable(fake, { __index = function () return function () end end }) },
    { kind = 'item', id = 12458, name = '大地の鉢巻', augment = 'Subtle Blow+3, VIT+2' })
theme.TextColored = old_tc
local saw_head, saw_sep
for _, d in ipairs(drawn) do
    if d == 'sep' then saw_sep = true end
    if type(d) == 'table' and d.t == '【オーグメント】' then saw_head = d.c end
end
check(saw_sep, 'separator before the augment')
check(saw_head and same(saw_head, item_tip.AUGMENT_HEAD_COLOR), 'header drawn in the augment color')
local plain = item_tip.lines(nil, { kind = 'item', id = 12458, name = '大地の鉢巻' })
for _, ln in ipairs(plain) do check(not ln.augment and not ln.augment_head, 'no augment line without data') end
