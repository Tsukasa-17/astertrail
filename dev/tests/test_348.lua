-- 0.1.348（t1083u・t1084u）：クエストの調べる物の印は、その手順の物だけに付ける。
-- Navigating the Nest の手順7（Buried Brais）で、本物の Buried Brais が見えていない間、名前の出ない相手の代わりの決まり
-- （同じマスか隣のマスの ???）で、Buried Gloves のそばの別の ???（番号 329）に印が付いていた。
-- 座標が分かっている相手は、その座標のそばの ??? だけ。CatsEye 独自のクエストは、座標が分からなければ ??? を代わりにしない。
require('fake_env')
local app = require('src.app')
eq(app.VERSION, '1.1.356', 'version')
local marks = require('src.core.marks')
dofile(ROOT .. '/astertrail.lua')
FAKE.events.load()
FAKE.player = { name = 'T348', zone = 197, tidx = 5, status = 0, x = 0, y = 0, z = 0 }
frames(2)
local D, PR = app._data(), app._progress()
PR:apply_game('quest.catseye.088', 'accepted')
PR:set_current_step('quest.catseye.088', 'quest.catseye.088#r07')
local w
for _, x in ipairs(marks.in_zone(marks.wanted(D, PR, {}), 197)) do
    if x.step_id == 'quest.catseye.088#r07' then w = x end
end
check(w and w.name == 'Buried Brais' and w.role == 'examine', 'Brais wanted')
check(w.pos and w.pos.x == 17.09 and w.pos.y == 286.9, 'Brais known position in the wanted entry')
check(w.catseye, 'catseye flag')
local function grid_of(ent, ww) return marks.grid_of(D, 197, ent.x, ent.y, ww and ww.map_n) end
local qm = { index = 329, name = '???', x = 44.44, y = 195.38, z = -2.60, kind = 'npc' }
local brais = { index = 0x70C, name = 'Buried Brais', x = 17.09, y = 286.90, z = -0.53, kind = 'npc' }
-- 本物が見えないときは、Gloves のそばの ??? に付けない（前は付いていた）
local m = marks.match({ w }, { qm }, { zone_id = 197, grid_of = grid_of })
eq(#m, 0, 'other ??? near Gloves: no mark')
-- 本物が見えれば本物だけ
m = marks.match({ w }, { qm, brais }, { zone_id = 197, grid_of = grid_of })
eq(#m, 1, 'one mark')
eq(m[1].entity.index, 0x70C, 'the real Buried Brais')
-- 座標が分かっていて、その場所の名前の出ない相手なら代わりにする（そのそばだけ）
m = marks.match({ w }, { { index = 900, name = '???', x = 18.0, y = 287.5, kind = 'npc' } }, { zone_id = 197, grid_of = grid_of })
eq(#m, 1, 'nameless entity at the known position still works')
-- CatsEye で座標の分からない調べる物は、??? を代わりにしない（0.1.349 で Boots に座標が入ったので、座標を外した写しで確かめる）
PR:set_current_step('quest.catseye.088', 'quest.catseye.088#r09')
local wb
for _, x in ipairs(marks.in_zone(marks.wanted(D, PR, {}), 197)) do
    if x.step_id == 'quest.catseye.088#r09' then wb = x end
end
check(wb and wb.name == 'Buried Boots', 'Boots wanted')
local wn = {}
for k, v in pairs(wb) do wn[k] = v end
wn.pos = nil
local near_boots = { index = 330, name = '???', kind = 'npc', grid = wb.grid }
eq(#marks.match({ wn }, { near_boots }, { zone_id = 197 }), 0, 'catseye without position: no stand-in ???')
FAKE.events.unload()
