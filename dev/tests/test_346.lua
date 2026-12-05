-- 0.1.346（t1073u・t1074u）：Navigating the Nest の Renovio の手順で、受け取る品を略した名前（ベレー・ダブレット・
-- グローブ・ブレー・ゲートル）で書いていたため、品として見分けられず（アイコン・吹き出し・所持が出ない）いた。
-- CatsEye の上書き DAT（日本語の品名）の正式名にし、品の番号を付けた。
require('fake_env')
local app = require('src.app')
eq(app.VERSION, '1.1.357', 'version')
local json = require('src.lib.json')
local function read(p) local f = assert(io.open(ROOT .. '/' .. p, 'rb')); local s = f:read('*a'); f:close(); return s end
local G = json.decode(read('data/guides/catseye_steps.json'))
local steps
for _, g in ipairs(G.guides) do
    if g.quest == 'quest.catseye.088' then steps = g.steps end
end
check(type(steps) == 'table', 'Navigating the Nest steps')
local want = {
    [14] = { 'ノクトベレー', 15161 }, [15] = { 'ノクトダブレット', 14422 }, [16] = { 'ノクトグローブ', 14854 },
    [17] = { 'ノクトブレー', 14323 }, [18] = { 'ノクトゲートル', 15311 },
}
for _, s in ipairs(steps) do
    local w = want[s.order]
    if w then
        local line = s.next_line_ja or ''
        check(line:find(w[1] .. 'を受け取る', 1, true), s.order .. ': full official name in the text: ' .. line)
        local hit
        for _, t in ipairs(s.item_terms or {}) do if t.name_ja == w[1] then hit = t end end
        check(hit and hit.item_id == w[2] and hit.kind == 'item', s.order .. ': item term with id ' .. w[2])
        want[s.order] = nil
    end
end
check(next(want) == nil, 'all five Renovio steps found')
-- 略した名前だけの書き方は残っていない
for _, s in ipairs(steps) do
    local line = s.next_line_ja or ''
    for _, short in ipairs({ 'ベレー', 'ダブレット', 'グローブ', 'ブレー', 'ゲートル' }) do
        local bare = line:gsub('ノクト' .. short, '')
        check(not bare:find('、' .. short .. 'を', 1, true), s.order .. ': no shortened ' .. short)
    end
end
-- 報酬の名前・番号も同じ
local Q = json.decode(read('data/quests/catseye.json'))
local qs = Q.quests or Q
local q
for _, x in pairs(qs) do if type(x) == 'table' and x.id == 'quest.catseye.088' then q = x end end
local names = {}
for _, r in ipairs(q.rewards) do names[#names + 1] = r.name_ja .. '=' .. tostring(r.item_id) end
eq(table.concat(names, ','), 'ノクトベレー=15161,ノクトダブレット=14422,ノクトグローブ=14854,ノクトブレー=14323,ノクトゲートル=15311', 'rewards')

-- (2) Bella・Larping Larzy の座標（実機の読み込み中の本体、2026-11-28）
local Tg = {}
for _, t in ipairs(Q.targets or {}) do Tg[t.id] = t end
local bella, larzy = Tg['npc.197.Bella'], Tg['mob.197.Larping_Larzy']
check(bella and bella.location.pos and bella.location.pos.x == 130.96 and bella.location.pos.y == -70.07, 'Bella position')
eq(bella.location.map and bella.location.map.n, 2, 'Bella MAP 2')
eq(bella.location.grid, 'J-9', 'Bella J-9')
check(larzy and larzy.location.pos and larzy.location.pos.x == 140.84 and larzy.location.pos.y == -85.61, 'Larping Larzy position')
eq(larzy.location.map and larzy.location.map.n, 2, 'Larzy MAP 2')
check(steps[2].target == 'mob.197.Larping_Larzy' and steps[2].accept_through == true, 'step 2 = Larzy, accepted after it')

-- (3) ターゲットのマス目：どれかの MAP で同じなら「ちょうど」（前は最初の MAP の J-5 だけを見て「離れている」）
local mk = require('src.core.marks')
eq(app.grid_text_dist('MAP 1:J-5、MAP 2:J-9、MAP 3:J-11、MAP 4:J-5', 'J-9', mk.grid_dist), 0, 'any map matches -> 0')
eq(app.grid_text_dist('MAP 1:J-5、MAP 3:J-11', 'J-9', mk.grid_dist), 2, 'nearest map distance')
eq(app.grid_text_dist('J-8', 'J-9', mk.grid_dist), 1, 'single grid')
eq(app.grid_text_dist('-', 'J-9', mk.grid_dist), nil, 'no grid')

-- (4) 受注の行で、受注までの手順にすぐチェック（Navigating the Nest は手順2まで → 今の手順は3）
dofile(ROOT .. '/astertrail.lua')
FAKE.events.load()
FAKE.player = { name = 'T346', zone = 197, tidx = 5, status = 0, x = 0, y = 0, z = 0 }
frames(2)
check(app.state.ready, 'logged in')
local PR = app._progress()
local D = app._data()
local ce = require('src.core.catseye')
local nest = D:quest('quest.catseye.088')
eq(ce.accept_step(nest), 'quest.catseye.088#r02', 'accept step from data mark')
check(ce.find(D, 'Navigating the Nest') ~= nil, 'find')
local okc, errc = pcall(app.catseye_chat_line, '\129\158 Quest Accepted: Navigating the Nest')
check(okc, 'chat line ok: ' .. tostring(errc))
eq(PR:state('quest.catseye.088'), 'accepted', 'accepted from chat')
check(PR:step_done('quest.catseye.088', 'quest.catseye.088#r01') and PR:step_done('quest.catseye.088', 'quest.catseye.088#r02'), 'steps 1-2 checked')
check(not PR:step_done('quest.catseye.088', 'quest.catseye.088#r03'), 'step 3 not checked')
local cur = PR:current_step('quest.catseye.088')
eq(type(cur) == 'table' and cur.id or cur, 'quest.catseye.088#r03', 'tracker moves to step 3')
-- 印の無いクエストは、最初の「開始の相手」の手順まで
for _, q in pairs(D.by_id) do
    if q.category == 'catseye' and q.id ~= 'quest.catseye.088' and q.start and q.start.target and q.steps and #q.steps > 2 and q.steps[1].target == q.start.target and q.repeatable == 'no' then
        eq(ce.accept_step(q), q.steps[1].id, q.id .. ': start talk is the accept step')
        app.catseye_chat_line('\129\158 Quest Accepted: ' .. q.catseye.game_name)
        eq(PR:state(q.id), 'accepted', q.id .. ': accepted')
        do
            check(PR:step_done(q.id, q.steps[1].id) and not PR:step_done(q.id, q.steps[2].id), q.id .. ': only step 1 checked')
        end
        break
    end
end
FAKE.events.unload()
