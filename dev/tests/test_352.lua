-- 0.1.352（t1100u、設計 §21-4）：サイトで見られる 5 か所の覚えた名声が全部ランク 9 なら、
-- 読み込みのときに自動では読まない（キャラごと。保存した値で決める）。設定のオン・オフは変えない。
-- 「今すぐ確認」は今までどおり読む。状態の行に出す。
require('fake_env')
local app = require('src.app')
eq(app.VERSION, '1.1.356', 'version')
local labels = require('src.ui.labels')
local ce = require('src.core.catseye')
eq(#ce.FAME_SITE_AREAS, 5, 'five site areas')

local BODY = '{"character":{"charid":58663,"charname":"Tsuyumi","nation":1,"accountType":0,'
    .. '"fame_sandoria":"670","fame_bastok":"945","fame_windurst":"0","fame_norg":"1985","fame_jeuno":"1020"}}'
dofile(ROOT .. '/astertrail.lua')
FAKE.events.load()
local platform = require('src.platform.ashita')
local urls = {}
platform.http_get = function (url, cb) if tostring(url):find('version.json', 1, true) then return false end 
    urls[#urls + 1] = url
    if tostring(url):find('/api/search/', 1, true) then cb('[{"charid":58663,"charname":"Tsuyumi"}]')
    elseif tostring(url):find('/api/char/', 1, true) then cb(BODY)
    else return false end
    return true
end
FAKE.player = { name = 'Tsuyumi', zone = 230, tidx = 5, status = 0, x = 0, y = 0, z = 0, char_id = 58663 }
frames(1)
local S = app._settings()
-- サイトのウィンダスが 1 なので、普通に自動で読む（Tsuyumi は今これ）
eq(app.state.ce.fame, 'done', 'windurst 1: auto read as before')
check(not app.fame_site_all_max(), 'not all 9')

local function all9()
    for _, a in ipairs(ce.FAME_SITE_AREAS) do S.fame[a] = { level = 9, at = 'x', source = 'site', points = 700 } end
end
-- 全部 9：自動では読まない
all9()
S.fame.rabao = { level = 3, at = 'y', npc = 'Waylea' }   -- サイトに無い地域は関係ない
check(app.fame_site_all_max(), 'all five are 9')
app.state.ce.fame = nil
local n = #urls
frames(3)
eq(#urls, n, 'all 9: no automatic read')
eq(app.state.ce.fame, 'all_max', 'status all_max')
eq(S.catseye.fame_auto, true, 'setting itself not changed')
local line = labels.catseye_fame_line(function (k) return k end, app.catseye_status())
eq(line, 'catseye.fame_all_max', 'status line')
local jf = io.open(ROOT .. '/locales/ja.json'); local jtxt = jf:read('*a'); jf:close()
check(jtxt:find('全部ランク9なので自動では読みません', 1, true), 'ja text')
-- 「今すぐ確認」は読む
check(app.catseye_fame_check_now(), 'check now still reads')
check(#urls > n, 'http used')
eq(S.fame.windurst.level, 1, 'site value applied')
eq(app.state.ce.fame, 'done', 'done after manual read')

-- 1 つでも 9 でなければ読む（話して覚えた 8 も含む）
all9(); S.fame.norg = { level = 8, at = 'z', npc = 'Washu' }
check(not app.fame_site_all_max(), 'norg 8 -> not all')
-- 1 つ欠けていても読む
all9(); S.fame.jeuno = nil
check(not app.fame_site_all_max(), 'missing jeuno -> not all')

-- 読み込み直し（保存した値で決まる）：全部 9 を保存してから再読み込み
all9()
check(app.save_settings(), 'saved')
FAKE.events.unload()
package.loaded['src.app'] = nil
dofile(ROOT .. '/astertrail.lua')
local app2 = require('src.app')
platform = require('src.platform.ashita')
local n2 = 0
platform.http_get = function (url, cb) if tostring(url):find('version.json', 1, true) then return false end  n2 = n2 + 1; return false end
FAKE.events.load()
FAKE.player = { name = 'Tsuyumi', zone = 230, tidx = 5, status = 0, x = 0, y = 0, z = 0, char_id = 58663 }
frames(3)
check(app2 ~= app, 'fresh app module')
local S2 = app2._settings()
eq(S2.fame.windurst and S2.fame.windurst.level, 9, 'saved all-9 values reloaded')
eq(n2, 0, 'after reload: no automatic read')
eq(app2.state.ce.fame, 'all_max', 'after reload: all_max')
FAKE.events.unload()
