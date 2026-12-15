-- 0.1.358：配布 zip から dev/ を外す／更新のダウンロード先を公式リリースだけにする／mkdir の os.execute をやめる／β の言い回しをやめる
require('fake_env')

local app = require('src.app')
local update = require('src.core.update')
local json = require('src.lib.json')
local sha256 = require('src.lib.sha256')
eq(app.VERSION, '1.1.358', 'version')

local function slurp(p)
    local f = io.open(p, 'rb'); if not f then return nil end
    local s = f:read('*a'); f:close(); return s
end
local function write(p, s)
    local f, e = io.open(p, 'wb'); if not f then return nil, e end
    f:write(s); f:close(); return true
end
local function mkdir(p) os.execute('mkdir -p "' .. p .. '"'); return true end
local function exists(p) local f = io.open(p, 'rb'); if f then f:close(); return true end return false end
local function isdir(p) return os.execute('test -d "' .. p .. '"') == 0 or os.execute('test -d "' .. p .. '"') == true end

local lua_src = slurp(ROOT .. '/astertrail.lua')
check(lua_src:find("addon.version = '1.1.358'", 1, true), 'astertrail.lua version')
local lst = json.decode(slurp(ROOT .. '/install_files.json'))
eq(lst.version, '1.1.358', 'install_files.json version matches')
for _, f in ipairs(lst.files) do
    check(not f.path:find('^dev/'), 'install list has no dev/: ' .. f.path)
end

-- 1) ダウンロード先の確認（公式リリースだけ）
local OK = 'https://github.com/Tsukasa-17/astertrail/releases/download/'
check(update.zip_url_ok(OK .. 'v1.1.358/astertrail-ui-1.1.358.zip'), 'official release url ok')
check(update.zip_url_ok(OK .. 'v0.1.282/a.zip'), 'tag/file with dots ok')
check(not update.zip_url_ok('http://github.com/Tsukasa-17/astertrail/releases/download/v1/a.zip'), 'http refused')
check(not update.zip_url_ok('https://example.com/astertrail-ui-1.1.358.zip'), 'other host refused')
check(not update.zip_url_ok('https://github.com/Other/astertrail/releases/download/v1/a.zip'), 'other owner refused')
check(not update.zip_url_ok('https://github.com/Tsukasa-17/other/releases/download/v1/a.zip'), 'other repo refused')
check(not update.zip_url_ok('https://github.com.evil.example/Tsukasa-17/astertrail/releases/download/v1/a.zip'), 'look-alike host refused')
check(not update.zip_url_ok('https://github.com@evil.example/Tsukasa-17/astertrail/releases/download/v1/a.zip'), 'userinfo refused')
check(not update.zip_url_ok(OK .. 'v1/a.zip?x=1'), 'query refused')
check(not update.zip_url_ok(OK .. 'v1/a.zip#x'), 'fragment refused')
check(not update.zip_url_ok(OK .. '../../x/a.zip'), 'dot-dot refused')
check(not update.zip_url_ok(OK .. 'v1/sub/a.zip'), 'extra path refused')
check(not update.zip_url_ok(OK .. 'v1/'), 'no file refused')
check(not update.zip_url_ok(OK .. 'v1/a b.zip'), 'space refused')
check(not update.zip_url_ok('HTTPS://github.com/Tsukasa-17/astertrail/releases/download/v1/a.zip'), 'case-changed scheme refused')
check(not update.zip_url_ok(nil) and not update.zip_url_ok(5) and not update.zip_url_ok(''), 'non-strings refused')
-- version.json の読み取りは今までどおり（書いてあるまま取り出す。ダウンロードの前に start_update が確かめる）
local man = update.manifest_in('{"version":"1.1.358","zip_url":"' .. OK .. 'v1.1.358/z.zip","sha256":"' .. string.rep('a', 64) .. '"}')
eq(man.zip_url, OK .. 'v1.1.358/z.zip', 'manifest zip_url')
-- 確認先（version.json）は変えていない（手元の版は空、公開版は raw の main の https）
check(update.URL == '' or update.URL == 'https://raw.githubusercontent.com/Tsukasa-17/astertrail/main/version.json', 'version.json url unchanged')

-- 文言（ja・en）
for _, lang in ipairs({ 'ja', 'en' }) do
    local t = json.decode(slurp(ROOT .. '/locales/' .. lang .. '.json'))
    check(type(t['update.err_bad_url']) == 'string' and #t['update.err_bad_url'] > 10, 'bad_url message ' .. lang)
    check(t['update.err_bad_url']:find('github.com/Tsukasa-17/astertrail/releases', 1, true), 'bad_url message names the official place ' .. lang)
end

-- 2) 外のプログラム・コードの実行が配布する Lua に無いこと
local h = io.popen('find "' .. ROOT .. '/src" -name "*.lua"')
local files = { ROOT .. '/astertrail.lua' }
for l in h:lines() do files[#files + 1] = l end
h:close()
check(#files > 60, 'found shipped lua files')
local FORBID = { 'os.execute', 'io.popen', 'loadstring', 'loadfile', 'dofile', 'setfenv', 'string.dump' }
for _, p in ipairs(files) do
    local s = slurp(p)
    for _, w in ipairs(FORBID) do
        check(not s:find(w, 1, true), p .. ' has ' .. w)
    end
    check(not s:find('[^%w_.:]load%s*%(') , p .. ' calls load(')
end

-- 3) β の言い回しが画面の文言・README に無いこと（「エレベーター」のベータは別）
for _, p in ipairs({ ROOT .. '/locales/ja.json', ROOT .. '/locales/en.json', ROOT .. '/README.md', ROOT .. '/NOTICE.md' }) do
    local s = slurp(p):gsub('レベータ', '')
    check(not s:find('β', 1, true), p .. ' has β')
    check(not s:lower():find('beta', 1, true), p .. ' has beta')
    check(not s:find('ベータ', 1, true), p .. ' has ベータ')
end
for _, p in ipairs(files) do
    local s = slurp(p):gsub('レベータ', '')
    check(not s:find('β', 1, true) and not s:lower():find('beta', 1, true), p .. ' has β/beta')
end

-- 4) cache フォルダは VanaCore の create_dir で作る（os.execute は呼ばない）
local ext = require('src.platform.vanacore_ext')
local real_vana = rawget(_G, 'vana')
local real_exec = os.execute
local function fake_vana(fs)
    local v = {}
    if real_vana then for k, x in pairs(real_vana) do v[k] = x end end
    v.fs = fs
    _G.vana = v
end
do
    local base = '/tmp/at358_cache_a/'
    real_exec('rm -rf "' .. base .. '"'); real_exec('mkdir -p "' .. base .. '"')
    local made = {}
    fake_vana({ create_dir = function (p) made[#made + 1] = p; real_exec('mkdir -p "' .. p .. '"'); return true end })
    ext.set_addon_dir(base)
    local execs = 0
    os.execute = function (c) execs = execs + 1; return real_exec(c) end
    local p = ext._gradient_file({ 1, 2, 3 }, { 4, 5, 6 }, 80, 18)
    os.execute = real_exec
    check(p ~= nil and exists(p), 'plate written into the cache folder')
    eq(#made, 1, 'create_dir called once')
    check(made[1]:find('cache$') ~= nil, 'create_dir got the cache folder: ' .. tostring(made[1]))
    eq(execs, 0, 'no os.execute')
end
do
    -- create_dir が無い（古い VanaCore）：エラーにならず、グラデ板が出ないだけ。os.execute も使わない
    local base = '/tmp/at358_cache_b/'
    real_exec('rm -rf "' .. base .. '"'); real_exec('mkdir -p "' .. base .. '"')
    fake_vana({})
    ext.set_addon_dir(base)
    local execs = 0
    os.execute = function (c) execs = execs + 1; return real_exec(c) end
    local ok, p = pcall(ext._gradient_file, { 9, 8, 7 }, { 6, 5, 4 }, 80, 18)
    os.execute = real_exec
    check(ok, 'no error without create_dir')
    eq(p, nil, 'no plate when the folder cannot be made')
    eq(execs, 0, 'no os.execute fallback')
    check(not isdir(base .. 'cache'), 'cache folder not created behind our back')
    -- 作れない（false を返す）ときも同じ
    fake_vana({ create_dir = function () return false end })
    ext.set_addon_dir('/tmp/at358_cache_c/')
    local ok2, p2 = pcall(ext._gradient_file, { 3, 3, 3 }, { 4, 4, 4 }, 80, 18)
    check(ok2 and p2 == nil, 'create_dir false: no plate, no error')
end
_G.vana = real_vana
os.execute = real_exec

-- 5) 画面の動き：公式以外の場所からはダウンロードを始めない
dofile(ROOT .. '/astertrail.lua')
FAKE.events.load()
FAKE.player = { name = 'Rb358', zone = 230, tidx = 5, status = 0 }
frames(1)
check(app.state.ready, 'logged in')
local P = require('src.platform.ashita')
local dl = {}
local chat = {}
P.http_download = function (url, path, cb) dl[#dl + 1] = url; return true end
P.chat_run = function (line) chat[#chat + 1] = line; return true end
local sha = string.rep('c', 64)
for _, url in ipairs({ 'http://github.com/Tsukasa-17/astertrail/releases/download/v1.1.359/a.zip',
                       'https://example.com/a.zip',
                       'https://github.com/Other/astertrail/releases/download/v1.1.359/a.zip' }) do
    app.state.update = { status = 'offer', version = '1.1.359', current = app.VERSION, zip_url = url, sha256 = sha }
    FAKE.printed = {}
    check(not app.start_update(), 'refused: ' .. url)
    eq(app.state.update.status, 'failed', 'failed state')
    eq(app.state.update.error, 'bad_url', 'bad_url error')
    eq(#dl, 0, 'nothing was downloaded')
    local said = false
    for _, l in ipairs(FAKE.printed or {}) do
        if tostring(l):find('公式リリース', 1, true) or tostring(l):find('official Astertrail release', 1, true) then said = true end
    end
    check(said, 'message printed in chat')
end
-- 公式の場所で sha256 が無いときは、今までどおり no_sha
app.state.update = { status = 'offer', version = '1.1.359', current = app.VERSION, zip_url = OK .. 'v1.1.359/a.zip' }
check(not app.start_update(), 'no sha refused')
eq(app.state.update.error, 'no_sha', 'no_sha still checked')
-- 窓のメッセージ
app.state.update = { status = 'failed', error = 'bad_url', version = '1.1.359', current = app.VERSION, zip_url = 'https://example.com/a.zip' }
FAKE.texts, FAKE.labels = {}, {}
frame(); frame()
local seen = false
for _, l in ipairs(FAKE.texts) do if l:find('公式リリース', 1, true) or l:find('official Astertrail release', 1, true) then seen = true end end
check(seen, 'popup shows the bad_url message')

-- 6) dev/ の無い配布 zip で、更新が最後まで通る（run_tests.py が /tmp/at358/release.zip を作る）
local zpath = '/tmp/at358/release.zip'
local raw = slurp(zpath)
check(raw and #raw > 1000, 'release zip built')
check(not raw:find('astertrail/dev/', 1, true), 'no dev/ entries in the zip')
check(raw:find('astertrail/install_files.json', 1, true) ~= nil, 'zip carries install_files.json')
check(raw:find('astertrail/astertrail.lua', 1, true) ~= nil, 'zip carries astertrail.lua')
local digest = sha256.of_string(raw)
local work = '/tmp/at358_live'
os.execute('rm -rf "' .. work .. '"')
mkdir(work .. '/addon/src'); mkdir(work .. '/tmp'); mkdir(work .. '/config')
local old_lua, old_app = "addon.version = '0.1.357'\n", "VERSION = '0.1.357'\n"
write(work .. '/addon/astertrail.lua', old_lua)
write(work .. '/addon/src/app.lua', old_app)
write(work .. '/addon/install_files.json', json.encode({ version = '0.1.357', files = {
    { path = 'astertrail.lua', sha256 = sha256.of_string(old_lua) },
    { path = 'src/app.lua', sha256 = sha256.of_string(old_app) },
} }))
P.addon_dir = function () return work .. '/addon/' end
P.config_dir = function () return work .. '/config/' end
P.temp_dir = function () return work .. '/tmp/' end
P.http_download = function (url, path, cb)
    FAKE.dl_url = url
    write(path, raw)
    cb(path)
    return true
end
chat = {}
local url = OK .. 'v1.1.358/astertrail-ui-1.1.358.zip'
app.state.update = { status = 'offer', version = '1.1.358', current = '0.1.357', zip_url = url, sha256 = digest }
check(app.start_update(), 'update started')
eq(FAKE.dl_url, url, 'downloaded the official url')
eq(app.state.update.status, 'reload', 'update finished: ' .. tostring(app.state.update.error))
eq(chat[#chat], '/addon reload astertrail', 'reload asked')
check((slurp(work .. '/addon/astertrail.lua') or ''):find("1.1.358", 1, true), 'astertrail.lua replaced')
check(exists(work .. '/addon/src/core/update.lua'), 'src files installed')
check(exists(work .. '/addon/data/manifest.json'), 'data installed')
check(not isdir(work .. '/addon/dev'), 'no dev/ folder installed')
eq(json.decode(slurp(work .. '/addon/install_files.json')).version, '1.1.358', 'install list updated')
check(exists(work .. '/addon/backups/prev/manifest.json') or isdir(work .. '/addon/backups/prev'), 'previous version kept for rollback')
-- 入れた Lua に、外のプログラム・コードの実行が無い
local vx = slurp(work .. '/addon/src/platform/vanacore_ext.lua')
check(vx and not vx:find('os.execute', 1, true), 'installed vanacore_ext has no os.execute')

-- 7) NOTICE.md：同梱の表の説明とライセンス（GPL-3.0）。配布 zip にも入る
local notice = slurp(ROOT .. '/NOTICE.md')
check(notice:find('## Tables included', 1, true), 'NOTICE has the tables section')
check(notice:find('src/core/zonedat.lua', 1, true) and notice:find('src/platform/cp932.lua', 1, true), 'NOTICE names both table files')
check(exists(ROOT .. '/src/core/zonedat.lua') and exists(ROOT .. '/src/platform/cp932.lua'), 'named files exist')
check(notice:find('GNU General Public License v3.0', 1, true) and notice:find('Copyright (C) 2026 Tsukasa', 1, true), 'NOTICE license: GPL-3.0, Tsukasa')
check(not notice:find('未決定', 1, true) and not notice:find('作業名', 1, true), 'NOTICE has no undecided license / working name')
local in_list = false
for _, f in ipairs(lst.files) do if f.path == 'NOTICE.md' then in_list = true end end
check(in_list, 'NOTICE.md is in install_files.json')
check(raw:find('astertrail/NOTICE.md', 1, true) ~= nil, 'NOTICE.md is in the release zip')

print('test_358 ok')
