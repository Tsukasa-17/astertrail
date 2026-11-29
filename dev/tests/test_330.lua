-- 0.1.330：CatsEye の手順で地図が出なかった所を、調べて確かめた分だけ補う（dev/catseye/location_overrides.json）
require('fake_env')
_G.vana = _G.vana or {}
_G.vana.encoding = _G.vana.encoding or {}
_G.vana.encoding.from_shift_jis = function (s) return s end
dofile(ROOT .. '/astertrail.lua')
local app = require('src.app')
local maps = require('src.core.maps')
eq(app.VERSION, '1.1.356', 'version')
local D = app._data()

local function loc(id)
    local s = D:step(id)
    check(s ~= nil, 'step ' .. id)
    return s and s.location
end
local function map_n(id)
    local l = loc(id)
    return l and l.map and (l.map.kind == 'number' and l.map.n or l.map.kind)
end

-- 0.1.333：手順は書き直し（#rNN）に変わったので、同じ場所の手順の番号に合わせた
-- Horutoto Hakken：Beetle's Burrow＝MAP 2、Rose Tower North＝MAP 4
eq(map_n('quest.catseye.090#r04'), 2, "Beetle's Burrow D-12")
eq(map_n('quest.catseye.090#r06'), 2, "Beetle's Burrow F-9")
eq(map_n('quest.catseye.090#r08'), 2, 'same map G-8')
eq(map_n('quest.catseye.090#r10'), 4, 'Rose Tower North G-7')
eq(map_n('quest.catseye.090#r13'), 4, 'Gate of Earth I-7')
eq(loc('quest.catseye.090#r13').grid, 'I-7', 'Gate of Earth grid')
eq(map_n('quest.catseye.090#r03'), 4, 'Gan-Ban MAP 4')
local f, warn = maps.pick_floor(D, loc('quest.catseye.090#r04'))
check(f ~= nil and f.map_n == 2 and warn == nil, 'floor picked without unknown-map warning')

-- ほかの確かめた所
eq(map_n('quest.catseye.087#r06'), 4, 'Garlaige Map #4 (Serket Room)')
eq(map_n('quest.catseye.087#r08'), 3, 'Garlaige Map #3')
eq(map_n('quest.catseye.089#r06'), 2, 'Eldieme brazier room (MAP 2)')
eq(map_n('quest.catseye.092#r06'), 1, 'Sun Gate outside (MAP 1)')
eq(map_n('quest.catseye.095#r16'), 2, 'Sea Serpent Grotto silver door map')
eq(map_n('quest.catseye.014#r03'), 'single', 'Lufaise Meadows Torn Page')
eq(loc('quest.catseye.003#r03').zone_id, 197, "Vantage Point is in Crawlers' Nest, not Metalworks")
eq(loc('quest.catseye.092#r02').zone_id, 233, "Hetfield is in Chateau d'Oraguille")
-- 確かめられない所は地図を出さない（推測しない）
-- 0.1.347〜：Crawlers' Nest の Buried Gloves は実機の座標から、前のマス目 I-8 に合う MAP 3（階は未確認）。Buried Boots はまだ不明
eq(map_n('quest.catseye.088#r05'), 3, "Crawlers' Nest Buried Gloves: MAP 3 from the in-game position")
eq(map_n('quest.catseye.088#r09'), 3, "Crawlers' Nest Buried Boots: MAP 3 from the in-game position (0.1.349)")
eq(loc('quest.catseye.085#r02'), nil, 'Mating Ground: zone not written, no place')

-- 地図の出る手順の数（0.1.329 は 162）
local shown = 0
for _, q in ipairs(D.all_quests) do
    if q.category == 'catseye' then
        for _, s in ipairs(q.steps or {}) do
            local l = s.location
            if l and l.map and (l.map.kind == 'single' or l.map.kind == 'number') then shown = shown + 1 end
        end
    end
end
check(shown >= 250, 'catseye steps with a map: ' .. shown)
