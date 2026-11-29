-- 0.1.351（t1099u、設計 §21-4）：名声を CatsEye の公式サイトの公開キャラ情報から読む。
-- 点数 → ランクは LandSandBoat scripts/data/fame.lua のゆるい表（2=50 … 9=613、上限 2500）。
-- サイトのキャラのページ（2026-11-28 08:18 JST）：サンドリア 9・バストゥーク 9・ウィンダス 1・ノーグ 9・ジュノ 9
require('fake_env')
local app = require('src.app')
eq(app.VERSION, '1.1.356', 'version')
local ce = require('src.core.catseye')
local settings = require('src.core.settings')

-- 表
local function r(p) return ce.fame_rank(p) end
eq(r(0), 1, '0 -> 1'); eq(r(49), 1, '49 -> 1'); eq(r(50), 2, '50 -> 2'); eq(r(124), 2, '124 -> 2')
eq(r(125), 3, '125'); eq(r(225), 4, '225'); eq(r(325), 5, '325'); eq(r(425), 6, '425')
eq(r(488), 7, '488'); eq(r(550), 8, '550'); eq(r(612), 8, '612'); eq(r(613), 9, '613'); eq(r(9999), 9, 'cap')
eq(r(nil), nil, 'nil'); eq(r(-1), nil, 'negative')

-- サイトの返事（点数は文字列）。同じ値が character.fame の下にもある
local BODY = '{"character":{"charid":58663,"charname":"Tsuyumi","nation":1,"accountType":0,"rank_sandoria":1,"rank_bastok":8,'
    .. '"fame_sandoria":"670","fame_bastok":"945","fame_windurst":"0","fame_norg":"1985","fame_jeuno":"1020",'
    .. '"fame":{"sandoria":"670","bastok":"945","windurst":"0","norg":"1985","jeuno":"1020"}}}'
local info = ce.char_info(BODY)
eq(info.mode, 0, 'mode still read')
local f = info.fame
eq(f.sandoria, 670, 'sandoria points'); eq(f.bastok, 945, 'bastok'); eq(f.windurst, 0, 'windurst')
eq(f.norg, 1985, 'norg'); eq(f.jeuno, 1020, 'jeuno directly'); eq(f.kazham, 0, 'kazham = windurst')
eq(f.rabao, nil, 'rabao not on the site')
local want = { sandoria = 9, bastok = 9, windurst = 1, norg = 9, jeuno = 9, kazham = 1 }
for area, lv in pairs(want) do eq(ce.fame_rank(f[area]), lv, area .. ' rank matches the site page') end
eq(ce.fame_points('{"character":{"accountType":0}}'), nil, 'no fame fields -> nil')

-- 設定：初期値オン、保存の読み直しで source・points が残る
eq(settings.merge({}).catseye.fame_auto, true, 'fame_auto default on')
eq(settings.merge({ catseye = { fame_auto = false } }).catseye.fame_auto, false, 'off kept')
local m = settings.merge({ fame = { bastok = { level = 9, at = 'x', source = 'site', points = 945 }, rabao = { level = 4, at = 'y', npc = 'Waylea' } } })
eq(m.fame.bastok.source, 'site', 'site source kept'); eq(m.fame.bastok.points, 945, 'points kept')
eq(m.fame.rabao.npc, 'Waylea', 'npc kept'); eq(m.fame.rabao.source, nil, 'npc entry has no site source')

-- アドオンに通す：読み込みのあと 1 回、サイトから読んで S.fame に入れる。話して覚えた値（ラバオ）は残す
dofile(ROOT .. '/astertrail.lua')
FAKE.events.load()
local platform = require('src.platform.ashita')
local urls, mode = {}, 'ok'
platform.http_get = function (url, cb)
    urls[#urls + 1] = url
    if mode == 'fail' then return false end
    if tostring(url):find('/api/search/', 1, true) then
        cb('[{"charid":58663,"charname":"Tsuyumi"}]')
    elseif tostring(url):find('/api/char/', 1, true) then
        cb(BODY)
    else
        return false
    end
    return true
end
FAKE.player = { name = 'Tsuyumi', zone = 230, tidx = 5, status = 0, x = 0, y = 0, z = 0, char_id = 58663 }
frames(1)
local S = app._settings()
S.fame = S.fame or {}
S.fame.rabao = { level = 4, at = '2026-11-20T10:00:00+09:00', npc = 'Waylea' }
S.fame.bastok = { level = 7, at = '2026-11-20T10:00:00+09:00', npc = 'Flaco' }
-- 読み込みのあと最初の読み取りは frames(1) で済んでいる。前に話して覚えた値の上に当てるのを確かめるため、もう一度自動で読ませる
app.state.ce.fame = nil
frames(3)
eq(app.state.ce.fame, 'done', 'fame read once after load')
for area, lv in pairs(want) do
    eq(S.fame[area] and S.fame[area].level, lv, area .. ' level from site')
    eq(S.fame[area] and S.fame[area].source, 'site', area .. ' source site')
end
eq(S.fame.rabao.level, 4, 'rabao (NPC only) kept'); eq(S.fame.rabao.npc, 'Waylea', 'rabao npc kept')
-- 受ける条件の判定にも同じ値
frames(1)
eq(app.state.rstat and app.state.rstat.fame and app.state.rstat.fame.bastok.level, 9, 'conditions use the site value')
-- 2 回目は読まない（自動は 1 回だけ）
local n = #urls
frames(3)
eq(#urls, n, 'no second automatic read')
-- 後で話して覚えたら、その値を使う（新しいほう）
S.fame.bastok = { level = 8, at = '2026-11-28T09:00:00+09:00', npc = 'Flaco' }
frames(2)
eq(S.fame.bastok.level, 8, 'NPC talk after the site read wins')
-- 今すぐ確認：読み直す。60 秒は続けて押せない
check(app.catseye_fame_check_now(), 'check now started')
eq(S.fame.bastok.level, 9, 'check now: site value again')
eq(app.catseye_fame_check_now(), false, 'cooldown')
check(app.catseye_status().fame_busy, 'button disabled during cooldown')
-- 読めなければ今の値のまま
app.state.ce.fame_check_at = -1000
mode = 'fail'
S.fame.bastok = { level = 6, at = 'z', npc = 'Flaco' }
app.catseye_fame_check_now()
eq(app.state.ce.fame, 'failed', 'failed status')
eq(S.fame.bastok.level, 6, 'failure keeps current value')
FAKE.events.unload()
