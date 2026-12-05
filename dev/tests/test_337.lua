-- 0.1.337：NPC との会話・トレード・ホームポイント（イベント中、画面表示はそのまま）は「会話中に隠す」、
-- カットシーン（イベント中で、パーティリスト・バフの窓が消えている）だけ「イベント中に隠す」
require('fake_env')
local app = require('src.app')
eq(app.VERSION, '1.1.357', 'version')
local settings = require('src.core.settings')
local marks_ui = require('src.ui.marks')
local ext = require('src.platform.vanacore_ext')
local json = require('src.lib.json')

local status, open, info = 0, false, nil
local HUD = { 'helpwind', 'titlewin', 'partywin', 'netstat', 'buff', 'logwindo', 'targetwi' }
local function win(names, focused, rects)
    local hud = false
    for _, n in ipairs(names) do if ext.CUTSCENE_HUD[n] then hud = true end end
    return { windows = names, hud = hud, focused = focused or {}, rects = rects or {} }
end
local hs = settings.hide_scenes_of({})
local function ui()
    return { settings = { marks = { hide_scenes = hs } }, state = {},
        platform = { self_status = function () return status end,
            game_menu_state = function () return open, info end, chat_open = function () return false end } }
end
-- Tsukasa の設定：イベントはオン、会話・メニューはオフ
hs.talk.on, hs.menu.on = false, false

-- 何もない
info = win(HUD)
eq(marks_ui.hide_now(ui()), nil, 'idle')
-- NPC に話しかけた（status 4、セリフの窓、画面表示はそのまま）→ 会話。会話オフなので消さない
status, open = 4, true
info = win({ 'helpwind', 'titlewin', 'partywin', 'netstat', 'buff', 'logwindo', 'rem4line' }, { 'rem4line' }, { { name = 'rem4line', x = 0, y = 0, w = 300, h = 80 } })
-- 0.1.344〜：イベント中のセリフの窓だけならイベント（カットシーンと見分けられない）
check((marks_ui.hide_now(ui()) or {}).scene == 'event', 'event dialogue hides as event (0.1.344)')
local now = marks_ui.scenes_now(ui(), { event = true, talk = true, menu = true })
eq(now.event, true, 'event dialogue is an event (0.1.344)')
-- ホームポイントの選択（イベント中のメニュー窓）→ 会話にまとめる
info = win({ 'helpwind', 'titlewin', 'partywin', 'netstat', 'buff', 'logwindo', 'query' }, { 'query' })
eq(marks_ui.hide_now(ui()), nil, 'home point: rings stay')
info = win({ 'helpwind', 'titlewin', 'partywin', 'netstat', 'buff', 'logwindo', 'mapframe' }, { 'mapframe' }, { { name = 'mapframe', x = 0, y = 0, w = 300, h = 300 } })
now = marks_ui.scenes_now(ui(), { event = true, talk = true, menu = true })
eq(now.menu, false, 'menu window inside an NPC event is talk'); eq(now.talk, true, 'counted as talk')
-- 窓の無いイベント（トレードの直後など）も会話
open = false
info = win(HUD)
check((marks_ui.hide_now(ui()) or {}).scene == 'event', 'event with HUD: event (0.1.344)')
-- カットシーン（画面表示が消える）→ イベント
open = true
info = win({ 'rem4line' }, { 'rem4line' })
local h = marks_ui.hide_now(ui())
check(h and h.all and h.scene == 'event', 'cutscene hides')
info = win({})
open = false
h = marks_ui.hide_now(ui())
check(h and h.scene == 'event', 'cutscene without windows hides')
-- 会話オンなら会話でも消える
hs.talk.on = true
info = win(HUD)
h = marks_ui.hide_now(ui())
check(h and h.scene == 'event', 'talk on: event still hides as event (0.1.344)')
hs.talk.on = false
-- 終わったら戻る
status = 0
info = win(HUD)
eq(marks_ui.hide_now(ui()), nil, 'back after the event')
-- 窓の一覧が読めない環境は今までどおり（status 4 はイベント）
status, info, open = 4, nil, nil
h = marks_ui.hide_now(ui())
check(h and h.scene == 'event', 'no window list: event as before')
status = 0
-- 記録（確かめ用）
check(#marks_ui.event_diag >= 1 and #marks_ui.event_diag <= marks_ui.EVENT_DIAG_MAX, 'event diag kept')
local last = marks_ui.event_diag[#marks_ui.event_diag]
check(type(last.at) == 'string' and last.cutscene_frames >= 1, 'diag counts')

-- ext：窓の一覧から画面表示の有無
local saved = _G.vana
_G.vana = { gameui = { windows = function () return { 'helpwind', 'partywin', 'rem4line' } end,
    window = function (n) return { focused = n == 'rem4line', x = 0, y = 0, w = 100, h = 40 } end },
    game = { target = function () return {} end } }
local o, i = ext.game_menu_state()
eq(i.hud, true, 'partywin -> hud'); eq(#i.windows, 3, 'all names')
_G.vana.gameui.windows = function () return { 'rem4line' } end
o, i = ext.game_menu_state()
eq(i.hud, false, 'no partywin/buff -> no hud')
_G.vana = saved

-- 説明の言葉
local function load(lang) local f = io.open(ROOT .. '/locales/' .. lang .. '.json'); local d = json.decode(f:read('*a')); f:close(); return d end
local ja, en = load('ja'), load('en')
check(ja['settings.hide_scene_event_tip']:find('カットシーン', 1, true) and ja['settings.hide_scene_event_tip']:find('会話中に隠す', 1, true), 'ja event tip')
check(ja['settings.hide_scene_talk_tip']:find('イベントでない', 1, true) and ja['settings.hide_scene_talk_tip']:find('ホームポイント', 1, true), 'ja talk tip')
check(en['settings.hide_scene_event_tip']:find('cutscene', 1, true), 'en event tip')
check(en['settings.hide_scene_talk_tip']:find('non-event', 1, true), 'en talk tip')
