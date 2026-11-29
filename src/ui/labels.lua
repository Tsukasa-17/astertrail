-- Astertrail - 状態などの表示（文字と形を併用。色だけに頼らない）

local labels = {}

-- 形（JIS の記号だけを使う）
labels.STATE_SHAPE = {
    not_accepted = '□',
    accepted = '△',
    completed = '●',
}

function labels.state(t, st)
    if st == 'unknown' or not labels.STATE_SHAPE[st] then st = 'not_accepted' end
    return labels.STATE_SHAPE[st] .. ' ' .. t('state.' .. st)
end

function labels.state_color(st)
    if st == 'accepted' then return 'accent' end
    if st == 'completed' then return 'good' end
    return 'muted'
end

-- 画面に出すクエスト／ミッション名：資料の日本語名。無ければ英語のまま（作らない）
function labels.qname(q)
    if not q then return '' end
    local n = q.name_ja_ref
    if type(n) == 'string' and n ~= '' then return n end
    return q.name_en or q.id or ''
end

-- 表示だけ：資料名の末尾に付いた「 注釈N …」脚注を落とす（資料ファイルは触らない）
function labels.strip_name_note(s)
    if type(s) ~= 'string' or s == '' then return s or '' end
    local a = s:find(' 注釈', 1, true)
    if not a then return s end
    local after = s:sub(a + #' 注釈')
    if after:find('^%d') then
        return s:sub(1, a - 1)
    end
    return s
end

-- 画面に出す名前（脚注を除く）。クラシックの一覧は labels.qname のまま。
-- CatsEye独自クエストの「今すぐ確認」の様子とモード（0.1.328〜）。出すものが無ければ nil
function labels.catseye_status_line(t, cst)
    cst = cst or {}
    local parts = {}
    if cst.status == 'sent' then parts[#parts + 1] = t('catseye.st_sent')
    elseif cst.status == 'read' then parts[#parts + 1] = t('catseye.st_read', { n = cst.n or 0 })
    elseif cst.status == 'no_reply' then parts[#parts + 1] = t('catseye.st_no_reply')
    elseif cst.status == 'unsupported' then parts[#parts + 1] = t('catseye.st_unsupported')
    elseif cst.status == 'not_catseye' then parts[#parts + 1] = t('catseye.st_not_catseye') end
    if cst.on_server == false then
        -- 0.1.353〜：CatsEye のサーバーにいない（vana.game.server().name）→ CatsEye 独自のクエストは隠している
        parts[#parts + 1] = t('catseye.not_on_server')
    elseif cst.confirmed == false then
        -- CatsEye のサーバーだが、モードはまだ確かめられていない（クエストは全部出している）
        parts[#parts + 1] = t(cst.site == 'reading' and 'catseye.confirming' or 'catseye.mode_unconfirmed')
    elseif cst.mode_key then
        parts[#parts + 1] = t('catseye.mode', { v = cst.mode_key:upper() })
    elseif cst.site == 'reading' then
        parts[#parts + 1] = t('catseye.mode_reading')
    else
        parts[#parts + 1] = t('catseye.mode_unknown')
    end
    if #parts == 0 then return nil end
    return table.concat(parts, '  ')
end

-- 0.1.351〜：名声をサイトから読んだ様子
function labels.catseye_fame_line(t, cst)
    local f = cst and cst.fame
    if f == 'reading' then return t('catseye.fame_reading') end
    if f == 'done' then return t('catseye.fame_done') end
    if f == 'failed' then return t('catseye.fame_failed') end
    if f == 'all_max' then return t('catseye.fame_all_max') end
    return nil
end

function labels.display_name(q)
    return labels.strip_name_note(labels.qname(q))
end

-- 本の報酬の列：資料の日本語名を「、」でつなぐ（無ければ空）
function labels.rewards_cell(q)
    local parts = {}
    for _, r in ipairs(q and q.rewards or {}) do
        local n = r.name_ja or r.name_en
        if n and n ~= '' then parts[#parts + 1] = n end
    end
    return table.concat(parts, '、')
end

function labels.reward(t, r)
    if r.kind == 'title' then return t('reward.title', { name = r.name_ja or r.name_en or '?' }) end
    -- 個数は別の欄（CatsEye、0.1.332〜）。名前の言葉（色・アイコン・吹き出し）は名前だけにする
    local cnt = (type(r.count) == 'number' and r.count > 1) and (' x' .. tostring(r.count)) or ''
    if r.kind == 'key_item' then return t('reward.key_item', { name = (r.name_ja or r.name_en or '?') .. cnt }) end
    return (r.name_ja or r.name_en or '?') .. cnt
end

function labels.need(t, n)
    local name = n.name_ja or n.name_en or '?'
    local s = t('need.count', { name = name, count = n.count or 1 })
    if n.kind == 'key_item' then s = t('need.key_item', { text = s }) end
    return s
end

-- 天候の指定がある書き方か（時間帯だけなら false）
local WEATHER_WORDS = { '晴', '曇', '霧', '熱波', '雨', 'スコール', '砂', '風', '雪', '吹雪', '雷', 'オーロラ', '神光', '闇' }
function labels.has_weather(text)
    if type(text) ~= 'string' or text == '' then return false end
    for _, w in ipairs(WEATHER_WORDS) do
        if text:find(w, 1, true) then return true end
    end
    return false
end

-- 時間帯・天候の1行。天候の指定があって、いまの天候が読めれば（現在: ○○）を足す
function labels.time_weather(t, text, weather_id)
    if labels.has_weather(text) and type(weather_id) == 'number' and weather_id >= 0 and weather_id <= 19 then
        return t('detail.time_weather_now', { text = text, now = t('weather.' .. weather_id) })
    end
    return t('detail.time_weather', { text = text })
end

return labels
