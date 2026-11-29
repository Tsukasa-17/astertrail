-- 0.1.331：ミッション・クエストのカード右上の ☆（ピン留め）。カード全体の当たりがクリックを取っても、
-- マウスが ☆ の上ならピン留め／解除になる（実機ではカードの選択だけになり、ピンが変わらなかった）
require('fake_env')
local app = require('src.app')
eq(app.VERSION, '1.1.356', 'version')
local theme = require('src.ui.theme')
local imgui = require('imgui')

dofile(ROOT .. '/astertrail.lua')
FAKE.events.load()
FAKE.player = { name = 'T331', zone = 230, tidx = 5, status = 0 }
frames(1)
local S = app._settings()
local P = app._progress()
local D = app._data()

-- 実機の重なりをまねる：☆ の InvisibleButton は決して true を返さない。カードの当たりは FAKE.clicks で true
local curs = { 10, 10 }
local pin_at = {}
local mx, my = -100, -100
local real_ib, real_set, real_get, real_mouse = imgui.InvisibleButton, imgui.SetCursorScreenPos, imgui.GetCursorScreenPos, imgui.GetMousePos
imgui.SetCursorScreenPos = function (p)
    if type(p) == 'table' then curs[1], curs[2] = tonumber(p.x or p[1]) or curs[1], tonumber(p.y or p[2]) or curs[2] end
end
imgui.GetCursorScreenPos = function () return { x = curs[1], y = curs[2] } end
imgui.GetMousePos = function () return { x = mx, y = my } end
imgui.InvisibleButton = function (id, size)
    if type(id) == 'string' and id:find('##sfp_', 1, true) then
        pin_at[id:sub(7)] = { curs[1], curs[2] }
        return false
    end
    return real_ib(id, size)
end

local function try(kind, qid)
    S.look = 'sf'; theme.set_look('sf')
    S.book.tab = kind
    app.close_all(); app.open_window('book'); frame(); frame()
    if app.select_in_book then pcall(app.select_in_book, qid, true) end
    frame()
    local at = pin_at[qid]
    if not at then return false end
    mx, my = at[1] + 9, at[2] + 9
    local before = P:is_pinned(qid)
    FAKE.clicks['##sfcard_' .. qid] = true; frame()
    eq(P:is_pinned(qid), not before, kind .. ' ' .. qid .. ': ☆ toggles pin')
    FAKE.clicks['##sfcard_' .. qid] = true; frame()
    eq(P:is_pinned(qid), before, kind .. ' ' .. qid .. ': ☆ again toggles back')
    -- ☆ の外でカードを押しても、ピンは変わらない
    mx, my = at[1] - 200, at[2] + 60
    FAKE.clicks['##sfcard_' .. qid] = true; frame()
    eq(P:is_pinned(qid), before, kind .. ': click outside ☆ does not pin')
    FAKE.clicks['##sfcard_' .. qid] = nil
    return true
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

local m = first_drawn('mission')
check(m ~= nil, 'a mission card with ☆ is drawn')
check(try('mission', m), 'mission tried')
local qq = first_drawn('quest')
check(qq ~= nil, 'a quest card with ☆ is drawn')
check(try('quest', qq), 'quest tried')

-- CatsEye のクエストも同じ（ピンは進み具合に残る）
local ce = 'quest.catseye.090'
check(D:quest(ce) ~= nil, 'catseye quest loaded')
local r = app.request('pin', ce)
check(r and r.ok, 'catseye quest can be pinned')
check(P:is_pinned(ce), 'catseye pinned')
app.request('unpin', ce)
check(not P:is_pinned(ce), 'catseye unpinned')

imgui.InvisibleButton, imgui.SetCursorScreenPos, imgui.GetCursorScreenPos, imgui.GetMousePos = real_ib, real_set, real_get, real_mouse
print('test_331 ok')
