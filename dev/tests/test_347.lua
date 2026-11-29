-- 0.1.347（t1075u）：Navigating the Nest の Buried Beret・Gloves・Brais の座標（実機の読み込み中の本体、2026-11-28 06:35 JST）
require('fake_env')
local app = require('src.app')
eq(app.VERSION, '1.1.356', 'version')
local json = require('src.lib.json')
local function read(p) local f = assert(io.open(ROOT .. '/' .. p, 'rb')); local s = f:read('*a'); f:close(); return s end
local Q = json.decode(read('data/quests/catseye.json'))
local Tg = {}
for _, t in ipairs(Q.targets or {}) do Tg[t.id] = t end
local function at(id, x, y, z, map, grid)
    local t = Tg[id]
    check(t and t.location and t.location.pos, id .. ': position')
    local p = t.location.pos
    check(p.x == x and p.y == y and p.z == z, id .. ': xyz')
    eq(t.location.map and t.location.map.n, map, id .. ': map')
    eq(t.location.grid, grid, id .. ': grid')
    check(type(t.location_sources) == 'table' and t.location_sources[1] and t.location_sources[1].name == 'in-game memory read 2026-11-28', id .. ': source')
end
at('obj.197.Buried_Beret', 121.95, 37.03, -32.57, 2, 'J-7')     -- その場で MAP 2 と確認。前の I-7 はどの MAP にも合わない
at('obj.197.Buried_Gloves', 49.99, 187.91, -0.73, 3, 'I-8')     -- 前のマス目に合う MAP 3（階は未確認）
at('obj.197.Buried_Brais', 17.09, 286.9, -0.53, 3, 'H-7')       -- 同上
-- Boots は 0.1.349 で座標を入れた（test_349）
-- 手順の文も J-7
local G = json.decode(read('data/guides/catseye_steps.json'))
for _, g in ipairs(G.guides) do
    if g.quest == 'quest.catseye.088' then
        check(g.steps[3].next_line_ja:find('(J-7)', 1, true) and not g.steps[3].next_line_ja:find('I-7', 1, true), 'step 3 text J-7')
    end
end
