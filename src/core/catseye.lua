--[[
  Astertrail - catseye（CatsEye独自クエスト。0.1.328〜、設計 §21）
  ここは文字の照合と判定だけ。チャットの読み取り・保存・通信は app と platform。

  受注・完了（§21-2）：サーバーがチャットに出す決まった行から、クエスト名だけを読む。
    「◇ Quest Accepted: 名前」「◆ Quest Completed: 名前」（記号は読まない。英語の部分で照合する）
  今すぐ確認（§21-2）：`!quest`（チャットコマンド）の返事を読む。
    === Quests accepted === / === Quests available === / === Quests completed === の見出しの下に
    「◇ 名前 (n/m)」が並ぶ。見出しで受注中・未受注・完了を決める。
  モード（§21-3）：公式サイトの公開キャラ情報の accountType（0=ACE、1=CW、2=WEW）。
  受けられないクエスト（§21-5）：シートの ACE・CW・WEW の印で、今のモードに無いものは一覧から隠す。
]]

local catseye = {}

catseye.CATEGORY = 'catseye'
catseye.MODES = { [0] = 'ace', [1] = 'cw', [2] = 'wew' }
-- 0.1.353〜（T-28）：CatsEye 独自のクエストのアイコンはモードで変わる（凡例：ACE＝緑の宝石、CW＝ピンク〜ラベンダーの宝石、WEW＝黒猫）。
-- モードが分からないときは ACE の絵
catseye.MODE_LOOK = { ace = 'ce_ace', cw = 'ce_cw', wew = 'ce_wew' }
function catseye.is_quest(q)
    return type(q) == 'table' and q.category == catseye.CATEGORY
end
function catseye.mode_look(mode)
    local key = catseye.MODES[tonumber(mode) or -1]
    return catseye.MODE_LOOK[key or 'ace'] or 'ce_ace'
end
-- 0.1.353〜：つないでいるサーバーが CatsEye か。ワールド一覧の名前（vana.game.server().name）を、英数字だけ・小文字にして
-- 'catseyexi' と同じか（CatsEyeXI・CatsEyeXi・catseye xi はどれも同じ）。名前が無ければ CatsEye ではない
catseye.SERVER_NAME = 'catseyexi'
function catseye.is_server(name)
    if type(name) ~= 'string' or name == '' then return false end
    return catseye.norm(name) == catseye.SERVER_NAME
end
-- 0.1.353〜：名前の検索（/api/search/characters）は使わない。ゲームのキャラID で /api/char/<ID> だけを読む
catseye.SITE_CHAR = 'https://catseyexi.com/api/char/'
-- 「今すぐ確認」で打つコマンド（チャットコマンド。通信を直接作らない）
catseye.COMMAND = '!quest'
-- 押してから返事を待つ秒数・続けて押せない秒数
catseye.LISTEN_SECONDS = 15
catseye.COOLDOWN_SECONDS = 5

-- 名前の照合用：英数字だけ・小文字（「Up, Up and Away!」と「Up, Up and Away」、「Boxed up」と「Boxed Up」）
function catseye.norm(s)
    if type(s) ~= 'string' then return '' end
    return (s:lower():gsub('[^%w]', ''))
end

-- 文字色などの制御（0x1E・0x1F・0x7F と次の 1 バイト）と、ほかの制御文字を落とす
function catseye.clean(s)
    if type(s) ~= 'string' then return nil end
    s = s:gsub('[\30\31\127].', ''):gsub('[%c]', ' ')
    return s
end

local function trim(s)
    return (tostring(s or ''):gsub('^%s+', ''):gsub('%s+$', ''))
end

-- 受注の行なら名前
function catseye.accepted_name(text)
    if type(text) ~= 'string' then return nil end
    text = catseye.clean(text)
    local n = text:match('Quest Accepted:%s*(.-)%s*$')
    if n and n ~= '' then return n end
    return nil
end

-- 完了の行なら名前
function catseye.completed_name(text)
    if type(text) ~= 'string' then return nil end
    text = catseye.clean(text)
    local n = text:match('Quest Completed:%s*(.-)%s*$')
    if n and n ~= '' then return n end
    return nil
end

-- `!quest` の見出しなら 'accepted' / 'available' / 'completed'
function catseye.section_of(text)
    if type(text) ~= 'string' then return nil end
    text = catseye.clean(text)
    local s = text:match('===%s*Quests%s+(%a+)%s*===')
    if s then
        s = s:lower()
        if s == 'accepted' or s == 'available' or s == 'completed' then return s end
    end
    return nil
end

-- `!quest` の1行（「◇ 名前 (n/m)」）。名前と n・m。先頭の記号（ゲームの文字コードのまま来ることもある）は読まない
function catseye.list_row(text)
    if type(text) ~= 'string' then return nil end
    text = catseye.clean(text)
    local body, n, m = text:match('^(.-)%s*%((%d+)/(%d+)%)%s*$')
    if not body then return nil end
    -- 先頭の、英数字・記号「'」でない文字（◇◆や Shift-JIS の 2 バイト）を落とす
    body = body:gsub('^[^%w\']+', '')
    body = trim(body)
    if body == '' then return nil end
    return body, tonumber(n), tonumber(m)
end

-- 見出しの状態 → 進み具合の状態
catseye.SECTION_STATE = { accepted = 'accepted', available = 'not_accepted', completed = 'completed' }

-- 名前 → クエスト（data の CatsEye 独自クエスト。ゲームの名前と、まとめた各段の名前）
-- 戻り値: q, part（何段目か）, parts（段の数）
function catseye.index(data)
    if data._ce_index then return data._ce_index end
    local idx = {}
    for _, q in pairs(data.by_id or {}) do
        local ce = q.catseye
        if q.category == catseye.CATEGORY and type(ce) == 'table' then
            local parts = ce.parts or {}
            idx[catseye.norm(ce.game_name or q.name_en)] = { q = q, part = #parts, parts = #parts, root = true }
            for i, p in ipairs(parts) do
                local k = catseye.norm(p)
                if not idx[k] then idx[k] = { q = q, part = i, parts = #parts, root = (i == 1) } end
            end
        end
    end
    data._ce_index = idx
    return idx
end

function catseye.find(data, name)
    local hit = catseye.index(data)[catseye.norm(name)]
    if not hit then return nil end
    return hit.q, hit
end

-- 0.1.346〜：受注の行が出たときに終わっている手順（その手順まで）。
-- 資料に accept_through の印がある手順（ゲームの会話で確かめたもの）。無ければ、最初の「開始の相手」の手順。
-- どちらも無ければ nil（推し量らない）
function catseye.accept_step(q)
    if type(q) ~= 'table' or type(q.steps) ~= 'table' then return nil end
    for _, s in ipairs(q.steps) do
        if s.accept_through then return s.id end
    end
    local start = type(q.start) == 'table' and q.start.target or nil
    if start then
        for _, s in ipairs(q.steps) do
            if s.target == start then return s.id end
        end
    end
    return nil
end

-- 完了の行のときの状態：まとめたクエストの途中の段なら受注中、最後の段かクエストそのものなら完了
function catseye.state_on_complete(hit)
    if not hit then return nil end
    if hit.root or hit.part >= hit.parts then return 'completed' end
    return 'accepted'
end

-- 今のモード・所属国で一覧に出すか。mode・nation が分からなければ出す（§21-3：分からないときは何もしない）
function catseye.visible(q, mode, nation)
    local ce = q and q.catseye
    if type(ce) ~= 'table' then return true end
    if ce.nation ~= nil and nation ~= nil and tonumber(ce.nation) ~= tonumber(nation) then return false end
    local key = catseye.MODES[tonumber(mode) or -1]
    if key and type(ce.modes) == 'table' and ce.modes[key] == false then return false end
    return true
end

-- 公開キャラ情報の返事から { mode = 0/1/2, nation = 0/1/2, name = '...' }。読めなければ nil
function catseye.char_info(body)
    if type(body) ~= 'string' or body == '' then return nil end
    local mode = tonumber(body:match('"accountType"%s*:%s*(%d+)'))
    if mode == nil or not catseye.MODES[mode] then return nil end
    local nation = tonumber(body:match('"nation"%s*:%s*(%d+)'))
    local name = body:match('"charname"%s*:%s*"([^"]*)"')
    local charid = tonumber(body:match('"charid"%s*:%s*"?(%d+)"?'))
    return { mode = mode, nation = nation, name = name, charid = charid, fame = catseye.fame_points(body) }
end

-- 0.1.353〜：返事がこのキャラのものか。accountType があり（info がある）、名前が同じ（大文字小文字は見ない）、
-- charid がゲームのキャラID と同じ。所属国は両方分かるときだけ比べる。戻り値：true か、false と理由
function catseye.check_char(info, id, name, nation)
    if type(info) ~= 'table' then return false, 'no character' end
    if not (type(info.name) == 'string' and type(name) == 'string' and info.name ~= '' and info.name:lower() == name:lower()) then
        return false, 'name mismatch'
    end
    if not tonumber(id) or tonumber(info.charid) ~= tonumber(id) then return false, 'id mismatch' end
    if nation ~= nil and info.nation ~= nil and tonumber(nation) ~= tonumber(info.nation) then return false, 'nation mismatch' end
    return true
end

-- 名声（0.1.351〜、設計 §21-4）：公開キャラ情報の fame_sandoria などの点数（文字列でも数でも読む）。
-- サイトに無い地域（セルビナ・ラバオ）は無い。カザム・マウラはウィンダスと同じ点数（LSB fame.lua）
catseye.FAME_SITE_AREAS = { 'sandoria', 'bastok', 'windurst', 'norg', 'jeuno' }
catseye.FAME_FIELDS = {
    { area = 'sandoria', key = 'fame_sandoria' },
    { area = 'bastok',   key = 'fame_bastok' },
    { area = 'windurst', key = 'fame_windurst' },
    { area = 'norg',     key = 'fame_norg' },
    { area = 'jeuno',    key = 'fame_jeuno' },   -- ジュノはこの欄をそのまま（サイトのキャラのページと同じ）
}
catseye.FAME_SAME_AS = { kazham = 'windurst' }
-- 点数 → ランク（LandSandBoat scripts/data/fame.lua のゆるい表。2 は 50 から … 9 は 613 から。上限 2500）
catseye.FAME_RANK_MIN = { 50, 125, 225, 325, 425, 488, 550, 613 }
catseye.FAME_MAX = 2500

function catseye.fame_rank(points)
    points = tonumber(points)
    if points == nil or points < 0 then return nil end
    if points > catseye.FAME_MAX then points = catseye.FAME_MAX end
    local rank = 1
    for i, v in ipairs(catseye.FAME_RANK_MIN) do
        if points >= v then rank = i + 1 end
    end
    return rank
end

-- { sandoria = 670, ... }。一つも読めなければ nil
function catseye.fame_points(body)
    if type(body) ~= 'string' then return nil end
    local out, any = {}, false
    for _, f in ipairs(catseye.FAME_FIELDS) do
        local v = body:match('"' .. f.key .. '"%s*:%s*"?(%-?%d+)"?')
        v = tonumber(v)
        if v then out[f.area] = v; any = true end
    end
    if not any then return nil end
    for area, from in pairs(catseye.FAME_SAME_AS) do
        if out[from] ~= nil then out[area] = out[from] end
    end
    return out
end

return catseye
