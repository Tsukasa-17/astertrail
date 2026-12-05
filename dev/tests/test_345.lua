-- 0.1.345（t1067u・t1068u）：トラッカーで選んだ件・絞り込みの欄・「ほかのルートも出す」を、
-- リロード・エリアチェンジ・ログインし直しのあとも保つ（設定＝キャラごと、いつもの保存）
require('fake_env')
local imgui = package.loaded['imgui']
local theme = require('src.ui.theme')
dofile(ROOT .. '/astertrail.lua')
FAKE.events.load()
local app = require('src.app')
local tr = require('src.ui.tracker')
local book = require('src.ui.book')
eq(app.VERSION, '1.1.357', 'version')
local function login(name)
    FAKE.player = { name = name, zone = 230, tidx = 5, status = 0, x = 0, y = 0, z = 0 }
    frames(1)
end
login('Keeper')
local S = app._settings()
local PR = app._progress()
S.tracker.visible = true; S.tracker.collapsed = false; S.tracker.view = 'tabs'
local QM, QA, QB = 'mission.sandoria.001', 'quest.bastok.005', 'quest.bastok.011'
for _, q in ipairs({ QM, QA, QB }) do app.request('pin', q) end
frame(); frame()

-- 選ぶ前は先頭。先頭を出しているだけでは保存に書かない
local function ui_of() return { state = app.state, settings = app._settings(), mark_settings_dirty = app.mark_settings_dirty } end
local first = tr.current_tab(ui_of(), PR:pinned_list())
check(first ~= nil, 'a first tab')
eq(S.tracker.tab_selected, nil, 'nothing saved before a choice')

-- 3番目を選ぶ（クリック・LB/RB と同じ入口）
local pick = PR:pinned_list()[3]
check(pick and pick ~= first, 'third tab differs from the first')
tr.select_tab(ui_of(), pick)
eq(S.tracker.tab_selected, pick, 'choice saved in settings')
check(app.state.settings_due ~= nil, 'settings save scheduled')

-- リロードと同じ：画面の覚え（state）が消えても、設定から戻す
app.state.tracker_tab = nil
eq(tr.current_tab(ui_of(), PR:pinned_list()), pick, 'reload: restored from settings')
eq(app.state.tracker_tab, pick, 'reload: state follows')

-- エリアチェンジ
FAKE.player.zone = 231; frames(2)
eq(tr.current_tab(ui_of(), PR:pinned_list()), pick, 'zone change: same tab')

-- 絞り込みの欄・ルート全部表示も設定に
S.book.sf_filters_open = true
S.eminence.sf_filters_open = true
book.set_show_all_routes(ui_of(), QA, true)
eq(S.book.show_all_routes[QA], true, 'show-all-routes saved in settings')

-- ログインし直し（保存して読み直す）
app.save_all('manual')
app.on_logout()
FAKE.events.load()
login('Keeper')
S = app._settings(); PR = app._progress()
app.state.tracker_tab = nil
eq(S.tracker.tab_selected, pick, 'relog: saved choice read back')
eq(tr.current_tab(ui_of(), PR:pinned_list()), pick, 'relog: same tab')
eq(S.book.sf_filters_open, true, 'relog: book filter panel still open')
eq(S.eminence.sf_filters_open, true, 'relog: eminence filter panel still open')
eq(book.show_all_routes(ui_of())[QA], true, 'relog: show-all-routes kept')
book.set_show_all_routes(ui_of(), QA, false)
eq(S.book.show_all_routes[QA], nil, 'show-all-routes off clears the key')

-- 選んでいた件がトラッカーから外れたら先頭へ（保存はそのまま、先頭は書かない）
app.request('unpin', pick); frame(); frame()
local now = tr.current_tab(ui_of(), PR:pinned_list())
eq(now, PR:pinned_list()[1], 'gone: falls back to the first')
eq(S.tracker.tab_selected, pick, 'fallback does not overwrite the saved choice')
-- また付けたら、その件に戻る
app.request('pin', pick); frame(); frame()
app.state.tracker_tab = nil
eq(tr.current_tab(ui_of(), PR:pinned_list()), pick, 'pinned again: saved choice comes back')

-- 別のキャラは別の設定（ほかのキャラの選びを持ち込まない）
app.save_all('manual'); app.on_logout(); FAKE.events.load()
login('Other')
eq(app._settings().tracker.tab_selected, nil, 'other character: own settings')

-- クラシック・SF の両方の窓で、保存した件のタブが選ばれて描ける
app.save_all('manual'); app.on_logout(); FAKE.events.load()
login('Keeper')
S = app._settings()
for _, look in ipairs({ 'classic', 'sf' }) do
    S.look = look; theme.set_look(look)
    app.state.tracker_tab = nil
    frame(); frame()
    eq(app.state.tracker_tab, pick, look .. ': drawn tracker uses the saved tab')
end
FAKE.events.unload()
