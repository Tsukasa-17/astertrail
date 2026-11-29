-- 0.1.350（t1091u）：Navigating the Nest の Buried Doublet の座標（実機の読み込み中の本体、2026-11-28 07:40 JST）
require('fake_env')
local app = require('src.app')
eq(app.VERSION, '1.1.356', 'version')
local marks = require('src.core.marks')
dofile(ROOT .. '/astertrail.lua')
FAKE.events.load()
FAKE.player = { name = 'T350', zone = 110, tidx = 5, status = 0, x = 0, y = 0, z = 0 }
frames(2)
local D, PR = app._data(), app._progress()
local t = D:target('obj.110.Buried_Doublet')
check(t and t.location.pos and t.location.pos.x == -698.62 and t.location.pos.y == -404.01 and t.location.pos.z == -26.86, 'Doublet xyz')
eq(t.location.zone_id, 110, 'Rolanberry Fields')
eq(t.location.grid, 'D-11', 'D-11')
eq(t.location_sources and t.location_sources[1] and t.location_sources[1].name, 'in-game memory read 2026-11-28', 'source')
eq(marks.grid_of(D, 110, -698.62, -404.01), 'D-11', 'Astertrail grid D-11')
-- 手順11・12 とも同じ相手。今の手順なら座標つきで探す一覧に入り、本物だけに印
PR:apply_game('quest.catseye.088', 'accepted')
for _, sid in ipairs({ 'quest.catseye.088#r11', 'quest.catseye.088#r12' }) do
    eq(D:step(sid).target, 'obj.110.Buried_Doublet', sid .. ' target')
    PR:set_current_step('quest.catseye.088', sid)
    local w
    for _, x in ipairs(marks.in_zone(marks.wanted(D, PR, {}), 110)) do
        if x.step_id == sid then w = x end
    end
    check(w and w.name == 'Buried Doublet' and w.pos and w.pos.x == -698.62, sid .. ': wanted with position')
    local real = { index = 0x707, name = 'Buried Doublet', x = -698.62, y = -404.01, z = -26.86, kind = 'npc' }
    local other = { index = 200, name = '???', x = -690.0, y = -400.0, kind = 'npc' }
    local m = marks.match({ w }, { other, real }, { zone_id = 110 })
    eq(#m, 1, sid .. ': one mark')
    eq(m[1].entity.index, 0x707, sid .. ': on the real Buried Doublet')
end
-- Misurgh の手順の文は変えていない
check(D:step('quest.catseye.088#r11').next_line_ja:find('Misurgh', 1, true), 'step 11 text unchanged (Misurgh)')
FAKE.events.unload()
