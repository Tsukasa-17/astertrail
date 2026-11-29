-- 0.1.353（T-28）：CatsEye 独自のクエストのアイコンをモードの絵に（ACE＝緑の宝石、CW＝ピンク〜ラベンダーの宝石、WEW＝黒猫）。
-- 足元・地図のリングは CatsEye 専用の色（すみれ色 #966EFF）。ふつうのクエスト・ミッションはそのまま
require('fake_env')
local app = require('src.app')
eq(app.VERSION, '1.1.356', 'version')
local ce = require('src.core.catseye')
local mc = require('src.core.marks')
local mu = require('src.ui.marks')
local settings = require('src.core.settings')

-- モード → 絵（分からなければ ACE）
eq(ce.mode_look(0), 'ce_ace', 'ACE'); eq(ce.mode_look(1), 'ce_cw', 'CW'); eq(ce.mode_look(2), 'ce_wew', 'WEW')
eq(ce.mode_look(nil), 'ce_ace', 'unknown -> ACE'); eq(ce.mode_look(9), 'ce_ace', 'bad -> ACE')
check(ce.is_quest({ category = 'catseye' }), 'is_quest'); check(not ce.is_quest({ category = 'quest' }), 'regular not')

-- 状態 → 見た目
eq(mc.ce_look('sub', 'ce_cw'), 'ce_cw', 'not accepted = mode icon only')
for _, st in ipairs({ 'progress', 'complete', 'blocked', 'unavailable', 'repeat' }) do
    eq(mc.ce_look(st, 'ce_wew'), 'ce_wew_' .. st, st .. ' = mode icon + badge')
    local b, s = mc.ce_parts('ce_wew_' .. st); eq(b, 'ce_wew', 'parts base ' .. st); eq(s, st, 'parts state ' .. st)
    eq(mc.look_state('ce_wew_' .. st), st, 'tooltip state ' .. st)
end
for _, k in ipairs({ 'hunt', 'fame', 'guard', 'main', 'talk', 'examine' }) do eq(mc.ce_look(k, 'ce_ace'), k, k .. ' unchanged') end
eq(mc.ce_parts('sub'), nil, 'regular look has no parts'); eq(mc.look_state('progress'), 'progress', 'regular tooltip')
eq(select(2, mc.ce_parts('ce_ace')), 'sub', 'bare = sub')

-- 頭上の絵のファイル（自作、64px）と、本・トラッカー・地図の絵（32px）
local ext = require('src.platform.vanacore_ext')
local function png_size(path)
    local f = io.open(path, 'rb'); if not f then return nil end
    local b = f:read(32); f:close()
    if b:sub(2, 4) ~= 'PNG' then return nil end
    local function u32(i) local a, b2, c, d = b:byte(i, i + 3); return ((a * 256 + b2) * 256 + c) * 256 + d end
    return u32(17), u32(21)
end
local n = 0
for _, m in ipairs({ 'ace', 'cw', 'wew' }) do
    for _, st in ipairs({ '', '_progress', '_complete', '_blocked', '_unavailable', '_repeat' }) do
        local look = 'ce_' .. m .. st
        eq(ext.ROLE_FILE[look], look .. '.png', 'role file ' .. look)
        local w, h = png_size(ROOT .. '/assets/marks/example/' .. look .. '.png')
        eq(w, 64, look .. ' 64 wide'); eq(h, 64, look .. ' 64 high')
        n = n + 1
    end
    local w, h = png_size(ROOT .. '/assets/icons/ce_' .. m .. '_32.png')
    eq(w, 32, m .. ' ui icon 32'); eq(h, 32, m .. ' ui icon 32 high')
end
eq(n, 18, 'eighteen overhead images')
-- 自分の絵の差し替えと同じ仕組み（無ければ example）
check(tostring(ext.mark_file('ce_cw_progress')):find('example', 1, true), 'bundled image used')

-- リングの色：設定の種類に入り、初期値はすみれ色。ほかの色と違う
local d = settings.defaults().marks
eq(d.ring_catseye[1], 150, 'r'); eq(d.ring_catseye[2], 110, 'g'); eq(d.ring_catseye[3], 255, 'b')
local found = false
for _, k in ipairs(settings.RING_KINDS) do if k == 'catseye' then found = true end end
check(found, 'catseye in ring kinds (settings colour row)')
for _, k in ipairs(settings.RING_KINDS) do
    if k ~= 'catseye' then
        local c = d['ring_' .. k]
        local dist = math.abs(c[1] - 150) + math.abs(c[2] - 110) + math.abs(c[3] - 255)
        check(dist > 120, 'catseye ring differs from ' .. k)
    end
end
eq(settings.merge({ marks = { ring_catseye = { 1, 2, 3 } } }).marks.ring_catseye[3], 3, 'user colour kept')

-- 足元のリング：いちばん優先の 1 件が CatsEye 独自のクエストならその色
local ui_r = { settings = { marks = {} } }
local rows = {
    { entity = { x = 1, y = 1, z = 0, index = 1 }, icon = 'progress', wanted = { { icon = 'progress', catseye = true } } },
    { entity = { x = 2, y = 2, z = 0, index = 2 }, icon = 'progress', wanted = { { icon = 'progress' } } },
}
local rings = mu.ground_rings(ui_r, rows, { x = 0, y = 0 })
local by = {}
for _, r in ipairs(rings) do by[r.kind] = r end
check(by.catseye ~= nil, 'catseye ring'); eq(by.catseye and by.catseye.color, '#966EFF', 'violet')
check(by.progress ~= nil, 'regular quest ring unchanged')

-- 見た目の選び方（頭上・本・トラッカー）
local ui_m = { catseye_look = function () return 'ce_wew' end }
eq(mu.w_look(ui_m, { icon = 'sub', catseye = true }), 'ce_wew', 'catseye wanted -> mode icon')
eq(mu.w_look(ui_m, { icon = 'complete', catseye = true }), 'ce_wew_complete', 'with badge')
eq(mu.w_look(ui_m, { icon = 'hunt', catseye = true }), 'hunt', 'hunt stays')
eq(mu.w_look(ui_m, { icon = 'sub' }), 'sub', 'regular stays')
eq(mu.row_look(ui_m, rows[1]), 'ce_wew_progress', 'row look catseye')
eq(mu.row_look(ui_m, rows[2]), 'progress', 'row look regular')
eq(mu.ce_base({}), 'ce_ace', 'no mode function -> ACE')

-- 描き方：絵が読めれば絵、読めなければ形。状態の札は右下
local calls
local dl = setmetatable({}, { __index = function (_, k)
    return function (_, ...) calls[#calls + 1] = { k, ... } end
end })
local function count(kind) local c = 0; for _, x in ipairs(calls) do if x[1] == kind then c = c + 1 end end; return c end
mu.set_ce_tex(function (look) return look == 'ce_cw' and 'TEX_CW' or nil end)
calls = {}; mu.draw_shape(dl, 'ce_cw', 50, 50, 8)
eq(count('AddImage'), 1, 'texture drawn'); eq(calls[1][2], 'TEX_CW', 'cw texture')
eq(count('AddCircleFilled'), 0, 'no badge for not accepted')
calls = {}; mu.draw_shape(dl, 'ce_cw_progress', 50, 50, 8)
eq(count('AddImage'), 1, 'texture + '); check(count('AddCircleFilled') >= 3, 'badge circle')
calls = {}; mu.draw_shape(dl, 'ce_ace', 50, 50, 8)
eq(count('AddImage'), 0, 'no texture -> shape'); check(count('AddCircleFilled') >= 3, 'fallback circle')
calls = {}; mu.draw_shape(dl, 'sub', 50, 50, 8)
eq(count('AddImage'), 0, 'regular quest icon unchanged')
mu.set_ce_tex(nil)

-- 地図のピン：CatsEye 独自のクエストだけ専用の色と絵
local mv = require('src.ui.map_view')
local pin = mv.catseye_pin({ settings = { marks = {} }, catseye_look = function () return 'ce_cw' end }, { category = 'catseye' })
check(pin and pin.look == 'ce_cw', 'map pin look'); eq(pin.color[1], 150, 'map ring colour')
eq(mv.catseye_pin({ settings = { marks = {} } }, { category = 'quest' }), nil, 'regular map pin unchanged')
calls = {}
mv._draw_overlay_for_test(dl, function (x, y) return x, y end, nil, { base_x = 5, base_y = 5 }, nil, { catseye = pin })
local saw_ring = false
for _, x in ipairs(calls) do if x[1] == 'AddCircleFilled' and x[4] == pin.ring then saw_ring = true end end
check(saw_ring, 'map ring in catseye colour')

-- アドオンに通す：モードは保存した公開キャラ情報（accountType）から。分からなければ ACE
dofile(ROOT .. '/astertrail.lua')
FAKE.events.load()
local platform = require('src.platform.ashita')
platform.http_get = function () return false end
FAKE.player = { name = 'Tester', zone = 230, tidx = 5, status = 0 }
frames(1)
local S = app._settings()
S.catseye.site.mode = nil
eq(app.catseye_look(), 'ce_ace', 'mode unknown -> ACE')
S.catseye.site.mode = 1; eq(app.catseye_look(), 'ce_cw', 'CW')
S.catseye.site.mode = 2; eq(app.catseye_look(), 'ce_wew', 'WEW')
S.catseye.site.mode = 0; eq(app.catseye_look(), 'ce_ace', 'ACE')
eq(app.catseye_icon_tex('../x'), nil, 'bad name refused')
-- 本・トラッカーを開いても落ちない（CatsEye のクエストがあれば絵を描く）
app.open_window('book'); frames(2)
app.close_all(); frames(1)
FAKE.events.unload()

-- 0.1.353（t1103u・t1104u）：CatsEye のキャラかは、ゲームのキャラID と名前で確かめる。名前では探さない。
-- 確かめられないあいだは CatsEye 独自のクエストをどこにも出さない
FAKE.ce_auto = false
local urls = {}
local site = { reply = nil }   -- id → 返事
local function start(name, id, http_ok)
    package.loaded['src.app'] = nil
    dofile(ROOT .. '/astertrail.lua')
    local a = require('src.app')
    local plat = require('src.platform.ashita')
    plat.http_get = function (url, cb) if tostring(url):find('version.json', 1, true) then return false end 
        urls[#urls + 1] = url
        if http_ok == false then return false end
        local cid = tostring(url):match('/api/char/(%d+)$')
        if cid then cb(site.reply(tonumber(cid))); return true end
        return false
    end
    FAKE.events.load()
    FAKE.player = { name = name, zone = 230, tidx = 5, status = 0, x = 0, y = 0, z = 0, char_id = id }
    frames(2)
    return a
end
local function body(id, name, mode)
    return '{"character":{"charid":' .. id .. ',"charname":"' .. name .. '","nation":1,"accountType":' .. (mode or 0) .. ',"fame_bastok":"945"}}'
end
local function ce_count(a)
    local c = 0
    for _, q in ipairs(a._data().quests) do if q.category == 'catseye' then c = c + 1 end end
    return c
end
local ce_q
do
    local a = app
    for _, q in ipairs(a._data().all_quests) do if q.category == 'catseye' and q.name_en then ce_q = q; break end end
end
check(ce_q ~= nil, 'a CatsEye quest in data')

-- A：CatsEye（サイトで確かめる）：キャラID 58663 の返事の名前と番号が同じ
site.reply = function (id) return id == 58663 and body(58663, 'Tsuyumi', 1) or '{"error":"Character not found"}' end
local a = start('Tsuyumi', 58663)
check(a.catseye_confirmed(), 'A: confirmed by id + name')
check(ce_count(a) > 0, 'A: CatsEye quests shown')
check(a._data():quest(ce_q.id) ~= nil, 'A: quest by id')
local Sa = a._settings()
eq(Sa.catseye.site.charid, 58663, 'A: saved id'); eq(Sa.catseye.site.name, 'Tsuyumi', 'A: saved name'); eq(Sa.catseye.site.mode, 1, 'A: saved mode')
eq(a.catseye_look(), 'ce_cw', 'A: CW icon')
for _, u in ipairs(urls) do check(not u:find('/api/search/', 1, true), 'never searched by name: ' .. u) end
check(urls[1] and urls[1]:find('/api/char/58663', 1, true), 'A: read by in-game id')
check(a.save_settings(), 'A: saved')
FAKE.events.unload()

-- ここから B〜G は CatsEyeXI のサーバーの上。クエストは出す。合わない返事のモードは使わず、保存もしない
local function no_search() for _, u in ipairs(urls) do check(not u:find('/api/search/', 1, true), 'never searched by name: ' .. u) end end

-- B：CatsEyeXI だが、キャラID 777 のキャラはサイトにいない。クエストは出す。保存（58663 の CW）は使わず、消さない
urls = {}
a = start('Tsuyumi', 777)
check(a.catseye_on_server(), 'B: on CatsEyeXI')
check(not a.catseye_confirmed(), 'B: mode not confirmed')
check(ce_count(a) > 0, 'B: CatsEye quests shown')
check(a._data():quest(ce_q.id) ~= nil, 'B: lookup works')
local Sb = a._settings()
eq(Sb.catseye.site.charid, 58663, 'B: save kept'); eq(Sb.catseye.site.mode, 1, 'B: saved mode not changed')
eq(a.catseye_look(), 'ce_ace', 'B: saved CW not used for the icon (ACE picture only)')
eq(a.catseye_status().mode_key, nil, 'B: saved mode not shown')
check(a.catseye_chat_line('Quest Accepted: ' .. ce_q.name_en), 'B: accept line read on CatsEye')
check(urls[1] and urls[1]:find('/api/char/777', 1, true), 'B: read by in-game id only')
no_search()
local line = require('src.ui.labels').catseye_status_line(function (k) return k end, a.catseye_status())
check(line:find('catseye.mode_unconfirmed', 1, true), 'B: status says mode not confirmed (not hidden)')
check(not line:find('not_on_server', 1, true), 'B: not told quests are hidden')
FAKE.events.unload()

-- C：番号は同じでも名前が違う（返事の名前と合わない）→ 出す。返事のモードは使わず保存しない
urls = {}
a = start('Otherguy', 58663)
check(not a.catseye_confirmed(), 'C: name mismatch not confirmed'); check(ce_count(a) > 0, 'C: shown')
eq(a._settings().catseye.site.mode, nil, 'C: response not saved'); eq(a.catseye_look(), 'ce_ace', 'C: ACE picture')
no_search()
FAKE.events.unload()

-- D：保存がこのキャラのもの（キャラID と名前が同じ）なら保存を使う。サイトの返事（charid が違う）は使われない
site.reply = function (id) return body(1, 'Tsuyumi', 0) end
urls = {}
a = start('Tsuyumi', 58663)
check(a.catseye_confirmed(), 'D: saved row (id + name match) used')
for _, u in ipairs(urls) do check(u:find('/api/char/58663', 1, true), 'D: only by id') end
eq(a.catseye_look(), 'ce_cw', 'D: saved mode used')
check(ce_count(a) > 0, 'D: shown')
FAKE.events.unload()

-- E：保存はあるがキャラID が違い、サイトも使えない（CatsEyeXI）→ 出す。保存のモードは使わない
urls = {}
a = start('Tsuyumi', 999, false)
check(not a.catseye_confirmed(), 'E: saved mode ignored when id differs'); check(ce_count(a) > 0, 'E: shown (site down)')
eq(a.catseye_look(), 'ce_ace', 'E: ACE picture')
FAKE.events.unload()

-- E2：保存の無いキャラで、サイトが使えない（CatsEyeXI）→ 出す。モードは無い
urls = {}
a = start('Freshchar', 31337, false)
check(ce_count(a) > 0, 'E2: shown, site down, no save'); eq(a.catseye_status().mode_key, nil, 'E2: no mode')
eq(a._settings().catseye.site.mode, nil, 'E2: nothing saved')
FAKE.events.unload()

-- E3：0.1.352 までの保存（name が無い）。キャラID で 1 回読み直し、失敗しても出す。古いモードは使わない
do
    urls = {}
    package.loaded['src.app'] = nil
    dofile(ROOT .. '/astertrail.lua')
    a = require('src.app')
    require('src.platform.ashita').http_get = function (url, cb) if tostring(url):find('version.json', 1, true) then return false end  urls[#urls + 1] = url; return false end
    FAKE.events.load()
    FAKE.player = { name = 'Oldsave', zone = 230, tidx = 5, status = 0, char_id = 2468 }
    frame()
    a._settings().catseye.site = { mode = 2, charid = 2468, nation = 1 }   -- 0.1.352 の形（name なし）
    a.state.ce.site = 'idle'
    frames(2)
    check(#urls >= 1, 'E3: re-read'); for _, u in ipairs(urls) do check(u:find('/api/char/2468', 1, true), 'E3: by id only') end
    eq(a.state.ce.site, 'failed', 'E3: re-read failed')
    check(ce_count(a) > 0, 'E3: still shown after failed re-read')
    eq(a.catseye_look(), 'ce_ace', 'E3: old mode (WEW) not used')
    FAKE.events.unload()
end

-- F：保存の無いキャラで、返事の charid が違う → 出す・保存しない
urls = {}
a = start('Newchar', 4321)
check(not a.catseye_confirmed(), 'F: id mismatch not confirmed'); check(ce_count(a) > 0, 'F: shown')
eq(a._settings().catseye.site.mode, nil, 'F: not saved')
FAKE.events.unload()

-- G：キャラID が読めない → サイトは読まない（名前で探さない）。CatsEyeXI なので出す
urls = {}
package.loaded['src.app'] = nil
dofile(ROOT .. '/astertrail.lua')
a = require('src.app')
require('src.platform.ashita').http_get = function (url, cb) if tostring(url):find('version.json', 1, true) then return false end  urls[#urls + 1] = url; return false end
FAKE.events.load()
FAKE.player = { name = 'Tsuyumi', zone = 230, tidx = 5, status = 0, char_id = 5, ent_server_id = 6 }
frames(2)
check(not a.catseye_confirmed(), 'G: party/entity ids differ -> no id'); eq(#urls, 0, 'G: nothing read'); check(ce_count(a) > 0, 'G: shown')
FAKE.events.unload()

-- H：サーバーの名前がまだ無い（ロビーの前）。保存（A）が合っていても使わない・サイトも見ない。名前が出たら当たる
FAKE.server = false
urls = {}
a = start('Tsuyumi', 58663)
check(not a.catseye_confirmed(), 'H: no server name -> not CatsEye'); eq(ce_count(a), 0, 'H: hidden'); eq(#urls, 0, 'H: no site call')
eq(a.catseye_look(), 'ce_ace', 'H: look function not using the saved CW')
FAKE.server = 'CatsEyeXI'
frames(1)
check(a.catseye_confirmed(), 'H: confirmed once the name appears'); check(ce_count(a) > 0, 'H: shown after')
FAKE.events.unload()

-- I：ほかのサーバー（名前が違う）。保存の無いキャラでもサイトを見ない
FAKE.server = 'Horizon'
urls = {}
a = start('Newbie', 8888)
check(not a.catseye_confirmed(), 'I: other server'); eq(#urls, 0, 'I: no site call (mode, fame)'); eq(ce_count(a), 0, 'I: hidden')
eq(a.catseye_fame_check_now(), false, 'I: fame check refused')
FAKE.events.unload()
-- 同じ名前のキャラが別のサーバーにいても（キャラID も同じでも）、サーバーの名前で外れる
urls = {}
a = start('Tsuyumi', 58663)
check(not a.catseye_confirmed(), 'I: same name + id on another server not CatsEye'); eq(#urls, 0, 'I: nothing read')
eq(ce_count(a), 0, 'I: same name + id on Horizon hidden'); eq(a.catseye_look(), 'ce_ace', 'I: saved mode not used')
eq(a.catseye_chat_line('Quest Accepted: ' .. ce_q.name_en), false, 'I: accept line ignored'); eq(a.catseye_check_now(), false, 'I: !quest not sent')
check(require('src.ui.labels').catseye_status_line(function (k) return k end, a.catseye_status()):find('not_on_server', 1, true), 'I: status says hidden')
FAKE.events.unload()
FAKE.server = nil
FAKE.ce_auto = nil

-- サーバーの名前の比べ方：英数字だけ・大文字小文字は見ない。アドレス（host）では決めない
check(ce.is_server('CatsEyeXI'), 'CatsEyeXI'); check(ce.is_server('CatsEyeXi'), 'CatsEyeXi'); check(ce.is_server('catseye xi'), 'catseye xi')
check(not ce.is_server('server.catseyexi.com'), 'host is not the name'); check(not ce.is_server(nil), 'nil'); check(not ce.is_server(''), 'empty')
check(not ce.is_server('CatsEyeXII'), 'other name')
-- 公式 vana.game.server() の読み方
do
    local old = _G.vana
    local ext2 = require('src.platform.vanacore_ext')
    _G.vana = { game = { server = function () return { name = 'CatsEyeXI', host = 'server.catseyexi.com' } end } }
    eq(ext2.server_name(), 'CatsEyeXI', 'server name read')
    _G.vana = { game = { server = function () return { name = nil, host = 'server.catseyexi.com' } end } }
    eq(ext2.server_name(), nil, 'name nil (host not used)')
    _G.vana = { game = {} }
    eq(ext2.server_name(), nil, 'no function')
    _G.vana = { game = { character = function () return 'Tsuyumi', 58663 end } }
    local n2, id2 = ext2.character(); eq(n2, 'Tsuyumi', 'character name'); eq(id2, 58663, 'character id')
    _G.vana = old
end

-- 名前の検索は使わない（定数も関数も無い）
eq(ce.SITE_SEARCH, nil, 'no search url'); eq(ce.charid_from_search, nil, 'no search helper')
-- 照らし方
check(ce.check_char({ name = 'TSUYUMI', charid = 58663 }, 58663, 'Tsuyumi'), 'case-insensitive name')
eq(ce.check_char(nil, 1, 'a'), false, 'no character')
eq(select(2, ce.check_char({ name = 'A', charid = 2 }, 1, 'A')), 'id mismatch', 'id mismatch')
eq(select(2, ce.check_char({ name = 'A', charid = 1, nation = 0 }, 1, 'A', 2)), 'nation mismatch', 'nation mismatch')
