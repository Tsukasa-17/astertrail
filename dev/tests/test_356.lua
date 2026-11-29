-- 1.1.356（t1117u）：The Way of Wadi（quest.catseye.080）の 4 つの調べる物に、ゲームで確かめた MAP 1 と座標。
-- A Crystal Prelude (Bastok)（033）の Iron Wolf はまだ読めていないので空のまま。
require('harness')
local data_mod = require('src.core.data')
local maps = require('src.core.maps')

local D = data_mod.load(posix_fs(), ROOT .. '/data/')
eq(#D.errors, 0, 'data errors')
if D.map_floors and not D._map_by_zone then maps.bind(D) end
local function pins(loc)
    local list = maps.floors(D, loc.zone_id)
    local on = {}
    for _, f in ipairs(list) do if maps.dest_on_floor(f, loc, #list) then on[#on + 1] = f.map_n end end
    return table.concat(on, ',')
end
local W = {
    Galka_Footprint = { 'I-12', -145.86, -178.79, 3.28, { 1, 4, 7, 10, 11 } },
    Sunken_Junk = { 'H-11', -231.45, -108.07, 4.41, { 2, 3 } },
    Damaged_Debris = { 'H-13', -212.25, -217.42, -0.21, { 5, 6 } },
    Dusty_Rust = { 'J-13', -63.36, -218.18, 4.58, { 8, 9 } },
}
local n_steps = 0
for name, w in pairs(W) do
    for _, n in ipairs(w[5]) do
        local st = D:step(('quest.catseye.080#r%02d'):format(n))
        eq(st.target, 'obj.191.' .. name, 'target r' .. n)
        local loc = st.location
        eq(loc.zone_id, 191, 'zone r' .. n); eq(loc.grid, w[1], 'grid r' .. n)
        eq(loc.map.kind, 'number', 'map known r' .. n); eq(loc.map.n, 1, 'MAP 1 r' .. n)
        check(loc.pos and loc.pos.x == w[2] and loc.pos.y == w[3] and loc.pos.z == w[4], 'pos r' .. n)
        eq(pins(loc), '1', 'pin on MAP 1 only r' .. n)
        n_steps = n_steps + 1
    end
    local t = D:target('obj.191.' .. name)
    check(t and t.location and t.location.pos and t.location.pos.x == w[2], 'target pos ' .. name)
end
eq(n_steps, 11, 'r01..r11')
-- r12（Metalworks の Brave Fang）はそのまま
local r12 = D:step('quest.catseye.080#r12').location
eq(r12.grid, 'G-9', 'r12 grid'); eq(r12.pos, nil, 'r12 no pos'); check(r12.map.kind ~= 'number', 'r12 no map number')
-- Iron Wolf は空のまま（MAP 未確認・座標なし）
local iw = D:step('quest.catseye.033#r01')
eq(iw.target, 'npc.191.Iron_Wolf', 'Iron Wolf')
eq(iw.location.map.kind, 'unknown', 'Iron Wolf map unknown'); eq(iw.location.pos, nil, 'Iron Wolf no pos')
eq(pins(iw.location), '', 'Iron Wolf no pin')
