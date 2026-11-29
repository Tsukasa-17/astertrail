-- 0.1.355（t1107u）：Navigating the Nest（quest.catseye.088）の地図の座標の抜け。
-- 「Bella に戻って渡す」（r04・r06・r08・r10・r13）は MAP が未確認・座標なしで、Crawlers' Nest（地図 4 枚）のどの地図にもピンが出なかった。
-- 2 回目の Buried Doublet（r12）も座標なし。手順1の Bella・手順11 の Doublet と同じ本体なので、ゲームで確かめた場所と座標を使う。
require('harness')
local data_mod = require('src.core.data')
local maps = require('src.core.maps')

local D = data_mod.load(posix_fs(), ROOT .. '/data/')
eq(#D.errors, 0, 'data errors')
if D.map_floors and not D._map_by_zone then maps.bind(D) end
local q = D:quest('quest.catseye.088')
check(q ~= nil, 'quest')
local function step(n) return D:step(('quest.catseye.088#r%02d'):format(n)) end

local floors = maps.floors(D, 197)
eq(#floors, 4, "Crawlers' Nest has 4 maps")
local function pins(loc)
    local list = maps.floors(D, loc.zone_id)
    local on = {}
    for _, f in ipairs(list) do if maps.dest_on_floor(f, loc, #list) then on[#on + 1] = f.map_n end end
    return table.concat(on, ',')
end

local b1 = step(1).location
for _, n in ipairs({ 1, 4, 6, 8, 10, 13 }) do
    local st = step(n)
    eq(st.target, 'npc.197.Bella', 'Bella r' .. n)
    local loc = st.location
    eq(loc.zone_id, 197, 'zone r' .. n); eq(loc.grid, 'J-9', 'grid r' .. n)
    eq(loc.map.kind, 'number', 'map known r' .. n); eq(loc.map.n, 2, 'MAP 2 r' .. n)
    check(loc.pos and loc.pos.x == 130.96 and loc.pos.y == -70.07 and loc.pos.z == -32.86, 'Bella pos r' .. n)
    eq(pins(loc), '2', 'pin on MAP 2 only r' .. n)
    local fl, why = maps.pick_floor(D, loc)
    eq(fl and fl.map_n, 2, 'pick MAP 2 r' .. n); eq(why, nil, 'no unknown_map warning r' .. n)
end
-- 埋まった品（MAP 3 はゲームの階の判定でも MAP 3）
for n, g in pairs({ [5] = 'I-8', [7] = 'H-7', [9] = 'G-7' }) do
    local loc = step(n).location
    eq(loc.map.n, 3, 'MAP 3 r' .. n); eq(loc.grid, g, 'grid r' .. n); check(loc.pos ~= nil, 'pos r' .. n)
    eq(pins(loc), '3', 'pin MAP 3 r' .. n)
end
-- 2 回目の Buried Doublet：手順11 と同じ座標
local d11, d12 = step(11).location, step(12).location
eq(step(12).target, 'obj.110.Buried_Doublet', 'Doublet r12')
check(d12.pos and d12.pos.x == d11.pos.x and d12.pos.y == d11.pos.y and d12.pos.z == d11.pos.z, 'Doublet r12 pos = r11')
eq(d12.grid, 'D-11', 'Doublet grid')
-- Renovio はゲームで読めていないので座標なし（場所は Selbina H-9 のまま）
for n = 14, 18 do
    local loc = step(n).location
    eq(step(n).target, 'npc.248.Renovio', 'Renovio r' .. n)
    eq(loc.zone_id, 248, 'Selbina r' .. n); eq(loc.grid, 'H-9', 'H-9 r' .. n)
    eq(loc.pos, nil, 'Renovio no invented pos r' .. n)
end
-- 同じ直しで、Horutoto Hakken（090）の「Gan-Ban に戻る」も手順3 で確かめた座標が付く
local g3 = D:step('quest.catseye.090#r03').location
for _, n in ipairs({ 5, 7, 9, 12, 15 }) do
    local loc = D:step(('quest.catseye.090#r%02d'):format(n)).location
    check(loc.pos and loc.pos.x == g3.pos.x and loc.pos.y == g3.pos.y, 'Gan-Ban pos 090 r' .. n)
    eq(loc.map.n, g3.map.n, 'Gan-Ban map 090 r' .. n)
end
-- 座標の無い at では覚え直さない：Chasing the Light（032）の Megasolus は今までどおり
eq(D:step('quest.catseye.032#r04').location.grid, 'M-6', '032 r04 unchanged')
eq(D:step('quest.catseye.032#r09').location.grid, 'M-6', '032 r09 unchanged')
