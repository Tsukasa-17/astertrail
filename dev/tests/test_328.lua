-- 0.1.328：CatsEye独自クエスト（設計 §21）。Catseye の区分・モードと所属国での絞り込み・受注／完了のチャット・!quest の返事
require('fake_env')
_G.vana = _G.vana or {}
_G.vana.encoding = _G.vana.encoding or {}
_G.vana.encoding.from_shift_jis = function (s) return s end
dofile(ROOT .. '/astertrail.lua')
local app = require('src.app')
local platform = require('src.platform.ashita')
local ce = require('src.core.catseye')
eq(app.VERSION, '1.1.356', 'version')

-- 文字の照合
eq(ce.accepted_name('\129\158 Quest Accepted: Up, Up and Away!'), 'Up, Up and Away!', 'accepted sjis')
eq(ce.completed_name('◆ Quest Completed: Give Me a Ring'), 'Give Me a Ring', 'completed utf8')
eq(ce.accepted_name('Hello there'), nil, 'not a quest line')
eq(ce.section_of('=== Quests accepted ==='), 'accepted', 'section accepted')
eq(ce.section_of('=== Quests completed ==='), 'completed', 'section completed')
eq(ce.section_of('=== Quest info ==='), nil, 'info is not a list section')
local n, a, b = ce.list_row('\129\158 Searching the Citadel (1/13)')
eq(n, 'Searching the Citadel', 'row name'); eq(a, 1, 'row n'); eq(b, 13, 'row m')
n = ce.list_row('◆ Horutoto Hakken (13/12)\30\1')
eq(n, 'Horutoto Hakken', 'row with color code')
n = ce.list_row("◇ 'X' Marks the Spot (0/4)")
eq(n, "'X' Marks the Spot", 'row keeps leading quote')
eq(ce.norm('Up, Up and Away!'), ce.norm('Up, Up and Away'), 'norm punctuation')
eq(ce.norm('Boxed up'), ce.norm('Boxed Up'), 'norm case')
local info = ce.char_info('{"character":{"charid":58663,"charname":"Kira","nation":1,"accountType":0}}')
eq(info.mode, 0, 'accountType'); eq(info.nation, 1, 'nation')
eq(ce.char_info('{"character":{"charid":1}}'), nil, 'no accountType -> nil')

-- 資料：区分はその他（misc）のすぐ後
local D = app._data()
local cats = {}
for i, c in ipairs(D.categories) do cats[c.id] = i end
check(cats.catseye ~= nil, 'catseye category')
eq(cats.catseye, cats.misc + 1, 'catseye right after misc')
local all = 0
for _, q in ipairs(D.all_quests) do if q.category == 'catseye' then all = all + 1 end end
check(all >= 80, 'catseye quests loaded: ' .. all)
eq(#D.errors, 0, 'no data errors')

-- モード・所属国で絞る（ACE・バストゥーク）
local function count_ce()
    local c = 0
    for _, q in ipairs(D.quests) do if q.category == 'catseye' then c = c + 1 end end
    return c
end
eq(count_ce(), all, 'unknown mode shows all')
D:apply_catseye_filter(0, 1)
local ace_bastok = count_ce()
check(ace_bastok < all and ace_bastok > 0, 'ACE + Bastok narrows: ' .. ace_bastok)
local preludes = 0
for _, q in ipairs(D.quests) do
    if q.catseye and q.catseye.nation ~= nil then
        preludes = preludes + 1
        eq(q.catseye.nation, 1, 'only Bastok prelude')
    end
    if q.catseye then check(q.catseye.modes.ace ~= false, 'ace only') end
end
eq(preludes, 0, 'preludes are CW only')
D:apply_catseye_filter(1, 1)
preludes = 0
for _, q in ipairs(D.quests) do
    if q.catseye and q.catseye.nation ~= nil then
        preludes = preludes + 1
        eq(q.catseye.nation, 1, 'only Bastok prelude (CW)')
    end
end
eq(preludes, 1, 'one prelude for CW Bastok')
check(D:quest('quest.catseye.001') ~= nil, 'hidden quest still by id')
D:apply_catseye_filter(nil, nil)
eq(count_ce(), all, 'reset')

-- チャットで受注・完了（ログインしてから）
local ran = {}
platform.chat_run = function (line) ran[#ran + 1] = line; return true end
FAKE.events.load()
FAKE.player = { name = 'Ce328', zone = 236, tidx = 5, status = 0 }
frames(2)
check(app.state.ready, 'logged in')
local PR = app._progress()
local S = app._settings()
eq(S.catseye.auto_read, true, 'auto read default on')
local ring = ce.find(D, 'Give Me a Ring')
check(ring ~= nil, 'find Give Me a Ring')
local up = ce.find(D, 'Up, Up and Away!')
check(up ~= nil, 'find Up, Up and Away! (sheet name differs)')
FAKE.events.text_in({ mode = 9, message = '\129\158 Quest Accepted: Give Me a Ring' })
eq(PR:state(ring.id), 'accepted', 'accepted from chat')
FAKE.events.text_in({ mode = 9, message = '\129\159 Quest Completed: Give Me a Ring' })
eq(PR:state(ring.id), 'completed', 'completed from chat')

-- 設定オフ：チャットでは変えない
S.catseye.auto_read = false
FAKE.events.text_in({ mode = 9, message = '\129\158 Quest Accepted: Up, Up and Away!' })
eq(PR:state(up.id), 'not_accepted', 'auto off: unchanged')

-- 今すぐ確認：!quest を打って、返事を読む（オフでも）
frames(6)
check(app.catseye_check_now(), 'check now sent')
eq(ran[#ran], '!quest', 'typed !quest')
check(not app.catseye_check_now(), 'cooldown')
local cit = ce.find(D, 'Searching the Citadel')
FAKE.events.text_in({ mode = 9, message = '=== Quests accepted ===' })
FAKE.events.text_in({ mode = 9, message = '\129\158 Searching the Citadel (1/13)' })
FAKE.events.text_in({ mode = 9, message = '\129\158 Up, Up and Away! (1/3)' })
FAKE.events.text_in({ mode = 9, message = '=== Quests available ===' })
FAKE.events.text_in({ mode = 9, message = '\129\158 Some Unknown Quest (0/2)' })
FAKE.events.text_in({ mode = 9, message = '=== Quests completed ===' })
FAKE.events.text_in({ mode = 9, message = '\129\159 Give Me a Ring (4/4)' })
eq(PR:state(cit.id), 'accepted', 'list: accepted')
eq(PR:state(up.id), 'accepted', 'list: accepted (button works with auto off)')
eq(PR:state(ring.id), 'completed', 'list: completed kept')
local st = app.catseye_status()
eq(st.status, 'read', 'status read')
eq(st.n, 3, 'read 3 known quests')

-- 本：Catseye の見出しの件数
local book = require('src.ui.book')
local c = book.category_counts(D, 'quest')
check((c.catseye or 0) > 0, 'chip count')
print('test_328 ok all=' .. all .. ' ace_bastok=' .. ace_bastok)
