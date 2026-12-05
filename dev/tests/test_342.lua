-- 0.1.342：近くのオブジェクト名に、CatsEye 独自の相手（サーバーがあとから出す 0x700〜）も出す。
-- 実機の Buried Tekko は index 0x702・kind npc・type 2・ターゲットできる・ゲームは名前を出していない。
-- 前は index < 0x400 だけを見ていて外れていた。0x400〜0x6FF（PC）はこれまでどおり外す。
require('fake_env')
local app = require('src.app')
eq(app.VERSION, '1.1.357', 'version')
local marks = require('src.core.marks')

local ents = {
    { index = 0x702, name = 'Buried Tekko', x = -62.54, y = -50.49, kind = 'npc', entity_type = 2 },
    { index = 0x701, name = 'Buried Headband', x = -260.0, y = -267.0, kind = 'npc', entity_type = 2 },  -- 遠い
    { index = 0x400, name = 'Tsuyumi', x = -63.36, y = -51.67, kind = 'pc', entity_type = 0 },
    { index = 0x450, name = 'Someone', x = -60, y = -50, kind = 'npc', entity_type = 2 },   -- PC の範囲は外す
    { index = 0x703, name = 'Trust', x = -60, y = -50, kind = 'npc', entity_type = 0 },     -- 物でない見た目は外す
    { index = 0x065, name = 'Maltha', x = -58.7, y = -59.18, kind = 'mob', entity_type = 0 },
    { index = 0x0F6, name = 'Gate: Magical Gizmo', x = -50, y = -40, kind = 'npc', entity_type = 3 },
}
local function idx(list) local o = {} for _, n in ipairs(list) do o[#o + 1] = string.format('0x%X', n.entity.index) end return table.concat(o, ',') end
local info = function (ent)
    return { type = ent.entity_type, targetable = true, name_shown = false }
end
eq(idx(marks.nearby_objects(ents, { px = -63.36, py = -51.67, radius = 50, info = info })), '0x702,0xF6', 'CatsEye 0x702 and retail door; PC range / trust / mob / far excluded')
-- ゲームが名前を出している相手には重ねない（0x700〜 でも同じ）
local shown = function (ent) return { type = ent.entity_type, targetable = true, name_shown = ent.index == 0x702 } end
eq(idx(marks.nearby_objects(ents, { px = -63.36, py = -51.67, radius = 50, info = shown })), '0xF6', 'name shown by game: skipped')

-- Horutoto Hakken 手順8の調べる物（Buried Kyahan）
dofile(ROOT .. '/astertrail.lua')
FAKE.events.load()
FAKE.player = { name = 'T342', zone = 192, tidx = 5, status = 0 }
frames(1)
local D = app._data()
local t = D:target('obj.192.Buried_Kyahan')
check(t ~= nil, 'Buried Kyahan target')
local p = t and t.location and t.location.pos
check(p and math.abs(p.x + 2.18) < 0.01 and math.abs(p.y - 13.86) < 0.01 and math.abs(p.z - 0.55) < 0.01, 'Buried Kyahan pos')
eq(t and t.location.grid, 'G-8', 'Buried Kyahan G-8')
eq(t and t.location.map and t.location.map.n, 2, 'Buried Kyahan MAP 2')
local function at(id, x, y, z, grid, n)
    local tt = D:target(id)
    check(tt ~= nil, id .. ' target')
    local pp = tt and tt.location and tt.location.pos
    check(pp and math.abs(pp.x - x) < 0.01 and math.abs(pp.y - y) < 0.01 and math.abs(pp.z - z) < 0.01, id .. ' pos')
    eq(tt and tt.location.grid, grid, id .. ' grid')
    eq(tt and tt.location.map and tt.location.map.n, n, id .. ' map')
end
at('npc.192.Gan_Ban', -262.77, 3.32, 0.00, 'H-8', 4)
at('obj.192.Earth_Key', -336.00, 138.13, 0.09, 'G-7', 4)
at('obj.192.Switch', -228.00, 151.10, -0.90, 'I-7', 4)
print('test_342 ok')
