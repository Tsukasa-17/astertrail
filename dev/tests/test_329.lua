-- 0.1.329：SF 地図の階タブ。狭い窓でも全部のタブに届くよう、入らない分は次の行へ折り返す（流砂洞の MAP 6 以降が見えなかった）
require('fake_env')
local map_sf = require('src.ui.map_sf')

-- 並べ方だけ
local pos, bottom = map_sf.layout_tabs({ 60, 60, 60, 60, 60, 60, 60, 60 }, {
    x1 = 120, limit1 = 300, x2 = 10, limit2 = 330, y = 4, row_h = 26, gap_x = 8, gap_y = 6,
})
eq(#pos, 8, 'all tabs placed')
eq(pos[1][1], 120, 'first tab after the title'); eq(pos[1][2], 4, 'first row')
eq(pos[2][1], 188, 'second tab in first row')
eq(pos[3][1], 10, 'third tab wraps to the left edge'); eq(pos[3][2], 36, 'second row')
for i, p in ipairs(pos) do
    local lim = (p[2] == 4) and 300 or 330
    check(p[1] + 60 <= lim, 'tab ' .. i .. ' fits its row')
end
check(bottom > 36 + 26, 'three rows: ' .. bottom)
-- 広ければ 1 行（今までどおり）
pos, bottom = map_sf.layout_tabs({ 60, 60, 60 }, { x1 = 120, limit1 = 900, x2 = 10, limit2 = 930, y = 4, row_h = 26 })
eq(pos[3][2], 4, 'wide: one row'); eq(bottom, 30, 'wide: one row bottom')
-- 1 行目に 1 つも入らないときは 2 行目から
pos = map_sf.layout_tabs({ 100 }, { x1 = 250, limit1 = 300, x2 = 10, limit2 = 330, y = 4, row_h = 26 })
eq(pos[1][1], 10, 'too wide for row 1 starts on row 2')
-- タブが行より広くても止まらない（その行に 1 つ）
pos = map_sf.layout_tabs({ 500, 60 }, { x1 = 10, limit1 = 300, x2 = 10, limit2 = 300, y = 4, row_h = 26 })
eq(#pos, 2, 'very wide tab still placed')

-- 実際の窓：流砂洞（8 枚）を狭い窓で開く
dofile(ROOT .. '/astertrail.lua')
local app = require('src.app')
eq(app.VERSION, '1.1.357', 'version')
local imgui = package.loaded['imgui']
local cur
local saved_scp = rawget(imgui, 'SetCursorScreenPos')
imgui.SetCursorScreenPos = function (p) cur = p; if saved_scp then return saved_scp(p) end end
local at = {}
local saved_ib = imgui.InvisibleButton
imgui.InvisibleButton = function (label, size)
    if cur and tostring(label):match('^##sffloor_') then at[label] = { cur[1], cur[2], size and size[1] or 0 } end
    return saved_ib(label, size)
end
FAKE.events.load()
FAKE.player = { name = 'Map329', zone = 208, tidx = 5, status = 0, x = 0, y = 0, z = 0 }
frames(1)
check(app.state.ready, 'logged in')
local S = app._settings()
local theme = require('src.ui.theme')
S.look = 'sf'
theme.set_look('sf')
S.map = S.map or {}
S.map.enabled = true
app.open_map(nil, nil, nil, { here = true })
frame(); frame()
check(app.state.open.map, 'SF map is open')
local n, rows = 0, {}
for i = 1, 8 do
    local p = at['##sffloor_' .. i]
    check(p ~= nil, 'MAP ' .. i .. ' tab drawn')
    if p then
        n = n + 1
        rows[p[2]] = true
        check(p[1] + p[3] <= 100 + 400 + 1, 'MAP ' .. i .. ' inside the window: ' .. p[1] .. '+' .. p[3])
    end
end
eq(n, 8, 'all 8 tabs of Quicksand Caves')
local nrows = 0
for _ in pairs(rows) do nrows = nrows + 1 end
check(nrows >= 2, 'tabs wrap onto more rows in a narrow window: ' .. nrows)
-- 7 枚目を押せる
FAKE.clicks['##sffloor_7'] = true
frame(); frame()
eq(app.state.map.map_n, 7, 'MAP 7 selectable')
print('test_329 ok rows=' .. nrows)
