-- 0.1.335：イベント中（カットシーン・NPC との会話・トレード）を届いた通信からも見る。
-- 自分の status（読み取り）が 0 のままでも、0x034 と 0x037（status 4）でリング・頭上の名前を消し、終われば戻す
require('fake_env')
local EW = require('src.core.event_watch')
local marks_ui = require('src.ui.marks')
local settings = require('src.core.settings')

local function p037(status)
    local t = {}
    for i = 1, 0x60 do t[i] = '\0' end
    t[1] = string.char(0x37)
    t[EW.STATUS_OFFSET + 1] = string.char(status)
    return table.concat(t)
end
-- 実機の 0x037（イベント中、status 4）の頭 0x31 バイト
local real = '\x37\x30\x51\x54' .. string.rep('\xFF', 32) .. '\x27\xE5\x00\x00\x00\x00\x64\x02\x38\x00\x64\x00\x04\x8F\xBF\xCF'

-- 部品だけ
local st = EW.new()
eq(EW.active(st), false, 'idle')
EW.on_packet(st, 0x037, real, 0)
eq(st.server_status, 4, 'real 0x037 status byte'); eq(EW.active(st), true, 'status 4 -> event')
EW.on_packet(st, 0x037, p037(0), 5)
eq(EW.active(st), false, 'status 0 -> over')
EW.on_packet(st, 0x034, '\x34\x1A', 10)
eq(EW.active(st), true, '0x034 (NPC talk / trade) -> event')
EW.on_packet(st, 0x037, p037(0), 10.2)
eq(EW.active(st), true, 'old 0x037 right after the start is ignored')
EW.on_packet(st, 0x037, p037(4), 11)
EW.on_packet(st, 0x052, '\x52\x04\x00\x00\x01', 12)
eq(EW.active(st), true, '0x052 alone does not end it')
EW.on_packet(st, 0x037, p037(0), 20)
eq(EW.active(st), false, 'ends with status 0')
EW.on_packet(st, 0x032, '\x32\x0A', 30); eq(EW.active(st), true, '0x032 -> event')
EW.on_packet(st, 0x00B, '', 31); eq(EW.active(st), false, 'zone out clears')
EW.on_packet(st, 0x033, '\x33', 40); eq(EW.active(st), true, '0x033 -> event')
EW.on_packet(st, 0x00A, '', 41); eq(EW.active(st), false, 'zone in clears')
EW.on_packet(st, 0x037, 'short', 50); eq(EW.active(st), false, 'short packet ignored')

-- 本体：packet_in から self_status が 4 になり、印が消えて戻る
dofile(ROOT .. '/astertrail.lua')
FAKE.events.load()
local app = require('src.app')
local platform = require('src.platform.ashita')
FAKE.player = { name = 'Evtest', zone = 234, tidx = 5, status = 0 }
frames(1)
check(app.state.ready, 'logged in')
eq(platform.self_status(), 0, 'idle status 0')
local ui = { settings = { marks = { hide_scenes = settings.hide_scenes_of({}) } }, state = {}, platform = platform }
eq(marks_ui.hide_now(ui), nil, 'idle: nothing hidden')
FAKE.events.packet_in({ id = 0x034, data = '\x34\x1A\x51\x54' .. string.rep('\0', 48) })
FAKE.events.packet_in({ id = 0x037, data = real })
eq(FAKE.player.status, 0, 'read status still 0 (as on CatsEyeXI)')
eq(platform.self_status(), 4, 'packets -> status 4')
local h = marks_ui.hide_now(ui)
check(h and h.all and h.scene == 'event', 'event hides rings and names')
eq(marks_ui.hide_rings_now(ui), true, 'rings hidden')
-- 注入された通信は見ない
FAKE.events.packet_in({ id = 0x037, data = p037(0), injected = true })
eq(platform.self_status(), 4, 'injected ignored')
FAKE.time = FAKE.time + 30
FAKE.events.packet_in({ id = 0x037, data = p037(0) })
eq(platform.self_status(), 0, 'event over -> back')
eq(marks_ui.hide_now(ui), nil, 'shown again')
-- 戦闘の status は今までどおり
FAKE.player.status = 1
eq(platform.self_status(), 1, 'combat still read')
FAKE.player.status = 0

-- バージョン
eq(app.VERSION, '1.1.356', 'version')
