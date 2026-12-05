-- 1.1.357（t1123u）：ゲームの表示を消したとき（F11 など）に隠す場面。
-- 検出は VanaCore の vana.ui.interface_hidden()。窓・クエスト名・オブジェクト名・入口のアイコンなどを隠す。
require('fake_env')

local hidden = false
local has_fn = true
_G.vana = {
    game = { target = function () return { menu_open = false } end },
    gameui = {
        windows = function () return {} end,
        window = function (n) return { name = n, focused = false, closing = false, hidden = false } end,
        catch = function () return 1 end, off = function () end,
        watch = function () return 1 end, unwatch = function () end,
        add = function () return true end, remove = function () end,
    },
    ui = { game_on_top = function () end },
}
vana.ui.interface_hidden = function () return hidden end

dofile(ROOT .. '/astertrail.lua')
FAKE.events.load()
local app = require('src.app')
local smod = require('src.core.settings')
local marks = require('src.ui.marks')
FAKE.player = { name = 'Rb357', zone = 230, tidx = 5, status = 0 }
frames(1)
local S = app._settings()
eq(app.VERSION, '1.1.357', 'version')
eq(addon.version, app.VERSION, 'astertrail.lua matches app.lua')

-- 場面の一覧に ui があり、初期値は「オン・印も窓も全部」
local found = false
for _, sc in ipairs(smod.HIDE_SCENES) do if sc == 'ui' then found = true end end
check(found, 'ui in HIDE_SCENES')
local e = S.marks.hide_scenes.ui
eq(e.on, true, 'ui default on')
for _, part in ipairs(smod.HIDE_PARTS) do eq(e[part], true, 'ui default part ' .. part) end
for _, w in ipairs(smod.HIDE_WINDOWS) do eq(e['win_' .. w], true, 'ui default win_' .. w) end
-- 前の保存（ui が無い）でも、初期値で出る。ほかの場面の窓の初期値は今までどおりオフ
local m = smod.merge({ marks = { hide_scenes = { combat = { on = true } } } }).marks
local h = smod.hide_scenes_of(m)
eq(h.ui.on, true, 'old save: ui default on'); eq(h.ui.win_book, true, 'old save: ui win_book on')
eq(h.combat.win_book, false, 'old save: combat win_book still off')
-- 保存してあるチェックは守る
m = smod.merge({ marks = { hide_scenes = { ui = { on = false, win_tracker = false } } } }).marks
h = smod.hide_scenes_of(m)
eq(h.ui.on, false, 'saved ui off'); eq(h.ui.win_tracker, false, 'saved win_tracker off'); eq(h.ui.win_book, true, 'missing win -> default on')

-- 場面の判定
local ui = { platform = require('src.platform.ashita'), state = app.state, settings = S }
hidden = false
eq(marks.scenes_now(ui, { ui = true }).ui, false, 'interface shown: not scene')
hidden = true
eq(marks.scenes_now(ui, { ui = true }).ui, true, 'interface hidden: scene')
eq(marks.scenes_now(ui, {}).ui, nil, 'not needed: not asked')
-- 関数が無いとき（古い VanaCore）は場面にしない
local keep = vana.ui.interface_hidden
vana.ui.interface_hidden = nil
eq(marks.scenes_now(ui, { ui = true }).ui, false, 'no api: never hides')
vana.ui.interface_hidden = function () error('boom') end
eq(marks.scenes_now(ui, { ui = true }).ui, false, 'api error: never hides')
vana.ui.interface_hidden = keep
hidden = false

-- 窓：トラッカー・本・コンパスなどが消え、戻ると出る
S.tracker.visible = true
S.compass.visible = true
cmd('/astertrail'); frames(0.3)
check(app.state.open.book, 'book open')
check(not app.scene_hides('tracker'), 'shown: tracker drawn')
check(app.book_visible() and not app.scene_hides('book'), 'shown: book drawn')
hidden = true; frames(0.3)
for _, w in ipairs(smod.HIDE_WINDOWS) do check(app.scene_hides(w), 'hidden: ' .. w .. ' hidden') end
check(app.scene_hides('_ui'), 'hidden: entry icon / map / notices hidden too')
hidden = false; frames(0.3)
for _, w in ipairs(smod.HIDE_WINDOWS) do check(not app.scene_hides(w), 'back: ' .. w .. ' drawn') end
check(not app.scene_hides('_ui'), 'back: _ui off')

-- 場面をオフにすると、表示を消しても隠さない
S.marks.hide_scenes.ui.on = false
hidden = true; frames(0.3)
check(not app.scene_hides('tracker'), 'ui scene off: tracker stays')
check(not app.scene_hides('_ui'), 'ui scene off: _ui stays')
eq(marks.hide_now(ui), nil, 'ui scene off: no marks hidden')
S.marks.hide_scenes.ui.on = true

-- 頭上のクエスト名・オブジェクト名（印・名前・近くの名前・リング）
hidden = false
eq(marks.hide_now(ui), nil, 'shown: marks not hidden')
hidden = true
local hn = marks.hide_now(ui)
check(hn ~= nil, 'hidden: marks hidden')
eq(hn.scene, 'ui', 'scene name')
eq(hn.all, true, 'everything hidden')
for _, part in ipairs(smod.HIDE_PARTS) do check(hn[part] == true, 'part hidden: ' .. part) end
-- 名前だけ残す設定は守る
S.marks.hide_scenes.ui.quest = false
hn = marks.hide_now(ui)
check(hn.quest ~= true and hn.names == true and hn.nearby == true, 'quest kept when unchecked')
S.marks.hide_scenes.ui.quest = true

-- 文言（ja・en）
local ja = require('src.lib.json').decode(io.open(ROOT .. '/locales/ja.json', 'r'):read('*a'))
local en = require('src.lib.json').decode(io.open(ROOT .. '/locales/en.json', 'r'):read('*a'))
eq(ja['settings.hide_scene_ui'], 'ゲームの表示を消したときに隠す', 'ja name')
check(ja['settings.hide_scene_ui_tip'] and #ja['settings.hide_scene_ui_tip'] > 20, 'ja tip')
check(en['settings.hide_scene_ui'] and en['settings.hide_scene_ui_tip'], 'en strings')

-- 設定画面に出る
app.open_window('settings'); frames(0.3)
require('src.ui.settings_ui').select_tab('input'); frames(0.3)

hidden = false
print('test_357 ok')
