-- 0.1.349（t1086u）：Navigating the Nest の Buried Boots の座標（実機の読み込み中の本体、2026-11-28 07:23 JST）
require('fake_env')
local app = require('src.app')
eq(app.VERSION, '1.1.356', 'version')
local marks = require('src.core.marks')
dofile(ROOT .. '/astertrail.lua')
FAKE.events.load()
FAKE.player = { name = 'T349', zone = 197, tidx = 5, status = 0, x = 0, y = 0, z = 0 }
frames(2)
local D, PR = app._data(), app._progress()
local t = D:target('obj.197.Buried_Boots')
check(t and t.location.pos and t.location.pos.x == -62.98 and t.location.pos.y == 247.01 and t.location.pos.z == -0.52, 'Boots xyz')
eq(t.location.map and t.location.map.n, 3, 'Boots MAP 3')
eq(t.location.grid, 'G-7', 'Boots G-7')
eq(t.location_sources and t.location_sources[1] and t.location_sources[1].name, 'in-game memory read 2026-11-28', 'source')
-- Astertrail のマス目の計算：MAP 3 で G-7（前のマス目と同じ）
eq(marks.grid_of(D, 197, -62.98, 247.01, 3), 'G-7', 'grid on MAP 3')
-- 今の手順なら、探す一覧に座標つきで入り、本物に印が付く。そばの別の ??? には付かない
PR:apply_game('quest.catseye.088', 'accepted')
PR:set_current_step('quest.catseye.088', 'quest.catseye.088#r09')
local w
for _, x in ipairs(marks.in_zone(marks.wanted(D, PR, {}), 197)) do
    if x.step_id == 'quest.catseye.088#r09' then w = x end
end
check(w and w.name == 'Buried Boots' and w.pos and w.pos.x == -62.98, 'Boots wanted with position')
local boots = { index = 0x70D, name = 'Buried Boots', x = -62.98, y = 247.01, z = -0.52, kind = 'npc' }
local other = { index = 331, name = '???', x = -55.0, y = 250.0, kind = 'npc' }
local function grid_of(ent, ww) return marks.grid_of(D, 197, ent.x, ent.y, ww and ww.map_n) end
local m = marks.match({ w }, { other, boots }, { zone_id = 197, grid_of = grid_of })
eq(#m, 1, 'one mark')
eq(m[1].entity.index, 0x70D, 'on the real Buried Boots')
FAKE.events.unload()
