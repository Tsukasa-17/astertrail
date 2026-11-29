-- 0.1.344：CatsEye（VanaCore）のカットシーンではパーティリスト・バフの窓が消えない（2026-11-28、Oggbi のイベント）。
-- イベント中はカットシーンとして隠す。イベントの中で選択肢・メニューの窓に操作が移っているときだけ会話。
require('fake_env')
local app = require('src.app')
eq(app.VERSION, '1.1.356', 'version')
local settings = require('src.core.settings')
local marks_ui = require('src.ui.marks')

local status, open, info = 0, false, nil
local hs = settings.hide_scenes_of({})
hs.talk.on, hs.menu.on = false, false   -- Tsukasa の設定：イベントだけオン
local function ui()
    return { settings = { marks = { hide_scenes = hs } }, state = {},
        platform = { self_status = function () return status end,
            game_menu_state = function () return open, info end, chat_open = function () return false end } }
end
-- 実機のカットシーン中の窓（MCP で読んだまま）
local CS = { windows = { 'helpwind', 'titlewin', 'partywin', 'netstat', 'buff', 'logwindo', 'rem4line', 'rem4li2' },
    focused = { 'rem4li2' }, hud = true, flag = true,
    rects = { { name = 'rem4line', x = 17, y = 1317, w = 232, h = 69 }, { name = 'rem4li2', x = 0, y = 376, w = 232, h = 93 } } }
status, open, info = 4, true, CS
local h = marks_ui.hide_now(ui())
check(h and h.scene == 'event' and h.rings and h.names, 'cutscene with party list shown: hidden')
-- イベントの中の選択肢（query に操作が移る）→ 会話（会話はオフなので消さない）
info = { windows = { 'helpwind', 'partywin', 'buff', 'logwindo', 'query' }, focused = { 'query' }, hud = true, rects = {} }
eq(marks_ui.hide_now(ui()), nil, 'choice inside event: talk (off)')
check(marks_ui.event_menu(info), 'event_menu sees query')
check(not marks_ui.event_menu(CS), 'dialogue windows are not a menu')
-- イベントでない NPC のセリフ（status 0）→ 会話
status, info = 0, { windows = { 'partywin', 'rem4line' }, focused = { 'rem4line' }, hud = true, rects = { { name = 'rem4line', x = 0, y = 0, w = 200, h = 60 } } }
eq(marks_ui.hide_now(ui()), nil, 'non-event NPC talk: talk (off)')
local now = marks_ui.scenes_now(ui(), { event = true, talk = true, menu = true })
eq(now.event, false, 'no event'); eq(now.talk, true, 'talk')
print('test_344 ok')
