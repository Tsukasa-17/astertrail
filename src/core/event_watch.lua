-- イベント中（カットシーン・NPC との会話・トレード）かを、届いた通信から見る（0.1.335〜。読むだけ）。
-- 0.1.334 までは自分の status（vana.game.self）が 4 かだけで見ていたが、CatsEyeXI では
-- カットシーン中も 0 のままのことがあり、リングや頭上の名前が消えなかった。
-- サーバーは自分の状態を 0x037 で送る（0x30 バイト目が status。4 がイベント）。
-- イベントの始まりは 0x032・0x033・0x034。エリアを出る（0x00B）・入る（0x00A）と区切る。
local M = {}

M.START = { [0x032] = true, [0x033] = true, [0x034] = true }
M.STATUS_PACKET = 0x037
M.STATUS_OFFSET = 0x30      -- e.data（4 バイトの頭から）の中の位置
M.EVENT_STATUS = 4
-- 始まりの直後に古い 0x037（status 0）が届いても終わりにしない秒数
M.START_GRACE = 1.0

function M.new()
    return { on = false, since = nil, server_status = nil }
end

-- 届いた通信を一つ見る。now は秒（platform.time）。戻り値: 変わったら true
function M.on_packet(st, id, data, now)
    if type(st) ~= 'table' then return false end
    id = tonumber(id)
    local before = st.on
    if M.START[id] then
        st.on, st.since = true, now
    elseif id == M.STATUS_PACKET then
        if type(data) == 'string' and #data > M.STATUS_OFFSET then
            local s = data:byte(M.STATUS_OFFSET + 1)
            st.server_status = s
            if s == M.EVENT_STATUS then
                if not st.on then st.on, st.since = true, now end
            elseif st.on then
                local young = st.since and now and (now - st.since) < M.START_GRACE
                if not young then st.on, st.since = false, nil end
            end
        end
    elseif id == 0x00A or id == 0x00B then
        st.on, st.since, st.server_status = false, nil, nil
    end
    return before ~= st.on
end

function M.active(st)
    return type(st) == 'table' and st.on == true
end

function M.reset(st)
    if type(st) == 'table' then st.on, st.since, st.server_status = false, nil, nil end
end

return M
