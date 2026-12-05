-- 0.1.341：カードの ☆（ピン留め）。実機の VanaCore の GetMousePos は表ではなく数 2 つ（x, y）を返す。
-- 0.1.331 は `local ok, mp = pcall(GetMousePos)` で y を捨てていたため、☆ の上かどうかがいつも偽になり、
-- カードを選ぶだけ（詳細が一瞬描き直される）でピンが変わらなかった。実機の返し方のまま確かめる。
-- あわせて CatsEye の Horutoto Hakken 手順4・6 の調べる物（Buried Headband / Buried Tekko）と座標。
require('fake_env')
local app = require('src.app')
eq(app.VERSION, '1.1.357', 'version')
local theme = require('src.ui.theme')
local imgui = require('imgui')

dofile(ROOT .. '/astertrail.lua')
FAKE.events.load()
FAKE.player = { name = 'T341', zone = 230, tidx = 5, status = 0 }
frames(1)
local S = app._settings()
local P = app._progress()
local D = app._data()

local curs = { 10, 10 }
local pin_at = {}
local mx, my = -100, -100
imgui.SetCursorScreenPos = function (p)
    if type(p) == 'table' then curs[1], curs[2] = tonumber(p.x or p[1]) or curs[1], tonumber(p.y or p[2]) or curs[2] end
end
imgui.GetCursorScreenPos = function () return { x = curs[1], y = curs[2] } end
-- 実機と同じ：数 2 つ
imgui.GetMousePos = function () return mx, my end
local real_ib = imgui.InvisibleButton
imgui.InvisibleButton = function (id, size)
    if type(id) == 'string' and id:find('##sfp_', 1, true) then
        pin_at[id:sub(7)] = { curs[1], curs[2] }
        return false   -- 実機の重なり：☆ の当たりはクリックを受けない
    end
    return real_ib(id, size)
end

local function first_drawn(kind, pred)
    S.look = 'sf'; theme.set_look('sf'); S.book.tab = kind
    pin_at = {}
    app.close_all(); app.open_window('book'); frame(); frame()
    for qid in pairs(pin_at) do
        local q = D:quest(qid)
        if q and (not pred or pred(q)) then return qid end
    end
end

local function try_sf(kind, qid)
    S.look = 'sf'; theme.set_look('sf'); S.book.tab = kind
    app.close_all(); app.open_window('book'); frame(); frame()
    frame()
    local at = pin_at[qid]
    if not at then return false end
    mx, my = at[1] + 9, at[2] + 9
    local before = P:is_pinned(qid)
    FAKE.clicks['##sfcard_' .. qid] = true; frame()
    eq(P:is_pinned(qid), not before, 'SF ' .. kind .. ' ' .. qid .. ': ☆ toggles pin (two-number mouse)')
    FAKE.clicks['##sfcard_' .. qid] = true; frame()
    eq(P:is_pinned(qid), before, 'SF ' .. kind .. ': ☆ again toggles back')
    mx, my = at[1] - 200, at[2] + 60
    FAKE.clicks['##sfcard_' .. qid] = true; frame()
    eq(P:is_pinned(qid), before, 'SF ' .. kind .. ': click outside ☆ does not pin')
    FAKE.clicks['##sfcard_' .. qid] = nil
    return true
end

local m = first_drawn('mission')
check(m ~= nil, 'mission card drawn')
check(try_sf('mission', m), 'mission tried')
local qq = first_drawn('quest')
check(qq ~= nil, 'quest card drawn')
check(try_sf('quest', qq), 'quest tried')

-- クラシック：表の左端の ☆ ボタン（カードの当たりと重ならない）でも切り替わる
S.look = 'classic'; theme.set_look('classic'); S.book.tab = 'quest'
app.close_all(); app.open_window('book'); frame(); frame()
local before = P:is_pinned(qq)
FAKE.clicks['bpin_' .. qq] = true; frame(); FAKE.clicks['bpin_' .. qq] = nil
eq(P:is_pinned(qq), not before, 'classic ☆ toggles pin')
FAKE.clicks['bpin_' .. qq] = true; frame(); FAKE.clicks['bpin_' .. qq] = nil
eq(P:is_pinned(qq), before, 'classic ☆ toggles back')

-- Horutoto Hakken の調べる物
local hh
for id = 1, 400 do
    local q = D:quest(string.format('quest.catseye.%03d', id))
    if q and q.name_en == 'Horutoto Hakken' then hh = q break end
end
check(hh ~= nil, 'Horutoto Hakken found')
local function tgt_of(step)
    local tid = step.target or (step.targets and step.targets[1])
    return tid and D.targets and D.targets[tid] or (D.target and D:target(tid)) or nil, tid
end
local found = {}
for _, st in ipairs(hh.steps or {}) do
    local tg, tid = tgt_of(st)
    if tid and tid:find('Buried_Headband', 1, true) then found.head = tg end
    if tid and tid:find('Buried_Tekko', 1, true) then found.tekko = tg end
end
check(found.head ~= nil, 'step target Buried Headband')
check(found.tekko ~= nil, 'step target Buried Tekko')
local p = found.head and found.head.location and found.head.location.pos
check(p and math.abs(p.x + 260) < 0.01 and math.abs(p.y + 267) < 0.01 and math.abs(p.z - 0.4) < 0.01, 'Buried Headband pos')
eq(found.head and found.head.location.map and found.head.location.map.n, 2, 'Buried Headband MAP 2')
eq(found.head and found.head.location.grid, 'D-12', 'Buried Headband D-12')
local p2 = found.tekko and found.tekko.location and found.tekko.location.pos
check(p2 and math.abs(p2.x + 62.54) < 0.01 and math.abs(p2.y + 50.49) < 0.01, 'Buried Tekko pos')
eq(found.tekko and found.tekko.location.grid, 'F-9', 'Buried Tekko F-9')
print('test_341 ok')
