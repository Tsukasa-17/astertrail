--[[
  Astertrail - 画面の部品
  ボタンと行は、選択（focus）に登録し、マウス・キー・パッドで同じ印を出す。
]]

local theme = require('src.ui.theme')
local gil = require('src.core.gil')
local focus = require('src.ui.focus')
local window = require('src.ui.window')
local CT = require('src.ui.colored_text')

local W = {}

-- マウスが動いたか（動いた時だけ hover で選択を動かす）
local mouse = { x = -1, y = -1, moved = false }

function W.frame_start(imgui)
    local x, y = imgui.GetMousePos()
    x, y = x or -1, y or -1
    mouse.moved = (x ~= mouse.x or y ~= mouse.y)
    mouse.x, mouse.y = x, y
end

-- defer=true の時は印を描かず、枠の位置を返す（表の中など、あとで描く時）
local function after_item(ui, win, id, focused, defer)
    local imgui = ui.imgui
    if imgui.IsItemHovered() and mouse.moved then
        focus.set(win, id, false, 'hover')
        focused = true
    end
    if focused then
        local x1, y1 = imgui.GetItemRectMin()
        local x2, y2 = imgui.GetItemRectMax()
        if focus.take_scroll(win, id) then imgui.SetScrollHereY(0.5) end
        if defer then return focused, { x1, y1, x2, y2 } end
        -- 選択枠は冒険の本と設定だけ（トラッカー・詳細だけ窓などには出さない）
        if focus.shows_frame(win) then
            theme.draw_focus(imgui, x1, y1, x2, y2, ui.reduce_motion)
        end
    end
    return focused
end
W.after_item = after_item


-- 本のミッション・クエスト一覧と同じ縁取り：見える文字は theme.Text*（フックがカーソル位置に縁を付ける）。
-- ボタンや Selectable の公式の文字は透明にし、同じ位置へ TextColored で描き直す。
local function visible_label(s)
    s = tostring(s or '')
    local i = s:find('##', 1, true)
    if i then s = s:sub(1, i - 1) end
    return s
end

local function cursor_xy(imgui)
    if type(imgui.GetCursorPosX) == 'function' and type(imgui.GetCursorPosY) == 'function' then
        return imgui.GetCursorPosX(), imgui.GetCursorPosY()
    end
    if type(imgui.GetCursorPos) == 'function' then
        local ok, a, b = pcall(imgui.GetCursorPos)
        if ok then
            if type(a) == 'table' then return a.x or a[1], a.y or a[2] end
            return a, b
        end
    end
    return nil, nil
end

local function set_cursor_xy(imgui, x, y)
    if x == nil or y == nil then return end
    if type(imgui.SetCursorPos) == 'function' then
        pcall(imgui.SetCursorPos, { x, y })
    elseif type(imgui.SetCursorPosX) == 'function' then
        pcall(imgui.SetCursorPosX, x)
        if type(imgui.SetCursorPosY) == 'function' then pcall(imgui.SetCursorPosY, y) end
    end
end

local function set_cursor_screen(imgui, x, y)
    if x == nil or y == nil then return false end
    if type(imgui.SetCursorScreenPos) == 'function' then
        local ok = pcall(imgui.SetCursorScreenPos, { x, y })
        if ok then return true end
    end
    -- 窓相対へ直す
    if imgui.GetWindowPos then
        local ok, a, b = pcall(imgui.GetWindowPos)
        if ok then
            local wx, wy
            if type(a) == 'table' then wx, wy = a.x or a[1], a.y or a[2] else wx, wy = a, b end
            wx, wy = tonumber(wx), tonumber(wy)
            if wx and wy then
                set_cursor_xy(imgui, x - wx, y - wy)
                return true
            end
        end
    end
    return false
end

function W.hide_item_text(imgui)
    local n = 0
    if type(imgui.PushStyleColor) == 'function' then
        if pcall(imgui.PushStyleColor, theme.C('ImGuiCol_Text'), { 0, 0, 0, 0 }) then n = n + 1 end
    end
    return n
end

function W.show_item_text(imgui, n)
    if n and n > 0 then pcall(imgui.PopStyleColor, n) end
end

-- 本の一覧と同じ縁取り（crisp_outline.paint_at）＋本文を、画面座標へ描く。ImGui の項目は増やさない。
function W.paint_label(imgui, x, y, text, color)
    text = visible_label(text)
    x, y = tonumber(x), tonumber(y)
    if text == '' or not x or not y then return end
    local key = color
    if key == 'muted' or key == 'disabled' then key = 'muted' end
    key = key or 'text'
    local outline = package.loaded['src.ui.crisp_outline']
    if outline and outline.in_line and outline.in_line() and outline.line_push then
        outline.line_push(x, y, text, theme.u32(key, 1))
        return
    end
    if outline and outline.active and outline.active() and type(outline.paint_at) == 'function' then
        pcall(outline.paint_at, imgui, x, y, text)
    end
    local dl = imgui.GetWindowDrawList and imgui.GetWindowDrawList()
    if not dl or not dl.AddText then return end
    pcall(dl.AddText, dl, { x, y }, theme.u32(key, 1), text)
end

-- 混在する行：縁を先に、本文をあとにまとめて描く
function W.line_pass(imgui, fn)
    local outline = package.loaded['src.ui.crisp_outline']
    if outline and outline.line_begin then outline.line_begin() end
    local ok, a, b, c = pcall(fn)
    if outline and outline.line_end then outline.line_end(imgui) end
    if not ok then error(a) end
    return a, b, c
end

-- 直前の部品の上にラベルを描く。align: 'center'（Button）または 'left'（リンク・Selectable＝項目の左上、本の一覧と同じ）。
function W.overlay_item_text(imgui, text, color, align, pad_x)
    text = visible_label(text)
    if text == '' then return end
    local r = W.item_rect(imgui)
    if not r then return end
    local x1, y1, x2, y2 = r[1], r[2], r[3], r[4]
    pad_x = tonumber(pad_x) or 0
    local tw, th = theme.measure_text(imgui, text)
    tw, th = tw or (x2 - x1), th or (y2 - y1)
    local tx, ty
    if align == 'left' then
        tx, ty = x1 + pad_x, y1
    else
        tx = x1 + pad_x + math.max(0, (x2 - x1 - pad_x - tw) / 2)
        ty = y1 + math.max(0, (y2 - y1 - th) / 2)
    end
    W.paint_label(imgui, tx, ty, text, color)
end

-- ボタン。戻り値: clicked（マウス or 決定）
function W.button(ui, win, id, label, opts)
    opts = opts or {}
    local imgui = ui.imgui
    label = tostring(label or '')
    -- no_focus：キー・パッドの選択に入れない（マウスだけで押す。詳細の ■/□ など、0.1.60〜）
    local focused, activated = false, false
    if not opts.no_focus then focused, activated = focus.item(win, id, opts.section, opts.row) end
    if opts.disabled then
        imgui.BeginDisabled(true)
        window.push(ui, 'disabled')
    end
    -- 公式のラベルは透明。見える文字は本の一覧と同じ TextColored（縁がずれない）
    local hid = W.hide_item_text(imgui)
    local clicked
    if opts.small then
        clicked = imgui.SmallButton(label .. '##' .. id)
    else
        clicked = imgui.Button(label .. '##' .. id, { opts.width or 0, 0 })
    end
    W.show_item_text(imgui, hid)
    W.overlay_item_text(imgui, label, opts.color or 'text', 'center')
    if opts.disabled then
        window.pop(ui, 'disabled')
        clicked, activated = false, false
    end
    if opts.tooltip and imgui.IsItemHovered() then imgui.SetTooltip(opts.tooltip) end
    if not opts.no_focus then after_item(ui, win, id, focused) end
    return clicked or activated
end

-- お知らせのボタンの当たり（0.1.291〜）。VanaCore の Binding は ImVec2 を表でしか受けない。
-- 0.1.290 は InvisibleButton(id, w, h) を先に呼んでいて、数値は「省略」扱いで大きさ (0,0) になり、
-- ImGui の check（imgui_widgets.cpp:834 size_arg.x != 0 && size_arg.y != 0）で当たりが無くなっていた。
-- pcall は成功するので表の呼び方に落ちず、マウスで押せなかった。いまは表の形だけで呼ぶ。
-- 当たりの上に Dummy を重ねない（GetItemRect / IsItemHovered はこの当たりを指す）。
function W._popup_hit(imgui, bid, bw, bh)
    bw = math.max(1, math.floor((tonumber(bw) or 1) + 0.5))
    bh = math.max(1, math.floor((tonumber(bh) or 1) + 0.5))
    if imgui.InvisibleButton then
        local ok, c = pcall(imgui.InvisibleButton, bid, { bw, bh })
        if ok then return c and true or false end
    end
    return false
end

local function popup_item_rect(imgui, bw, bh)
    local function xy(ok, a, b)
        if not ok then return nil, nil end
        if type(a) == 'table' then return tonumber(a.x or a[1]), tonumber(a.y or a[2]) end
        return tonumber(a), tonumber(b)
    end
    local x1, y1 = xy(pcall(imgui.GetItemRectMin))
    if not (x1 and y1) then return 0, 0, bw, bh end
    return x1, y1, x1 + bw, y1 + bh
end

-- お知らせ専用の豪華なボタン（0.1.198〜。クラシック／YunaUI）。金の縁・光・ホバー・押下・選択。
-- opts: { section, row, width, height, kind, alpha, disabled }
function W.popup_button(ui, win, id, label, opts)
    opts = opts or {}
    local imgui = ui.imgui
    label = tostring(label or '')
    local focused, activated = false, false
    if not opts.no_focus then focused, activated = focus.item(win, id, opts.section, opts.row) end
    local bw, bh = theme.popup_button_size(imgui, label)
    bw = tonumber(opts.width) or bw
    bh = tonumber(opts.height) or bh
    local clicked = W._popup_hit(imgui, label .. '##' .. id, bw, bh)
    if opts.disabled then clicked, activated = false, false end
    local x1, y1, x2, y2 = popup_item_rect(imgui, bw, bh)
    local hover = imgui.IsItemHovered and imgui.IsItemHovered() or false
    local pressed = imgui.IsItemActive and imgui.IsItemActive() or false
    theme.draw_popup_button(imgui, x1, y1, x2, y2, label, {
        hover = hover, pressed = pressed, focused = focused,
        kind = opts.kind or 'accept', alpha = opts.alpha,
        reduce_motion = ui.settings and ui.settings.reduce_motion,
    })
    if opts.tooltip and imgui.IsItemHovered and imgui.IsItemHovered() then imgui.SetTooltip(opts.tooltip) end
    if not opts.no_focus then after_item(ui, win, id, focused) end
    return clicked or activated
end

-- アストラルのお知らせボタン（0.1.291〜）。トラッカーの操作ボタンと同じ角切り枠（cut 4）＋シアンの線。
-- 完了は金の線。ホバーで塗りと線が明るく、押下で少し沈む。選択（キー・パッド）は SF の角ブラケット。
-- 丸角・金ベージュのクラシックの見た目（theme.draw_popup_button）は使わない。
function W.astral_popup_button(ui, win, id, label, opts)
    opts = opts or {}
    local imgui = ui.imgui
    label = tostring(label or '')
    local focused, activated = false, false
    if not opts.no_focus then focused, activated = focus.item(win, id, opts.section, opts.row) end
    local tw, th = theme.measure_text(imgui, label)
    tw, th = tonumber(tw) or 40, tonumber(th) or 16
    local bw = tonumber(opts.width) or math.max(72, tw + 28)
    local bh = tonumber(opts.height) or math.max(28, th + 12)
    local clicked = W._popup_hit(imgui, label .. '##' .. id, bw, bh)
    if opts.disabled then clicked, activated = false, false end
    local x1, y1, x2, y2 = popup_item_rect(imgui, bw, bh)
    local hover = imgui.IsItemHovered and imgui.IsItemHovered() or false
    local pressed = imgui.IsItemActive and imgui.IsItemActive() or false
    local a = tonumber(opts.alpha) or 1
    local sf = require('src.ui.sf_style')
    local dl = imgui.GetWindowDrawList and imgui.GetWindowDrawList()
    if dl and a > 0 then
        local colname = (opts.kind == 'complete') and 'gold' or 'sf_cyan'
        local lit = hover or focused
        local d = pressed and 1 or 0
        pcall(sf.frame, dl, x1, y1 + d, x2, y2 + d, {
            cut = 4,
            fill = theme.u32('bg', (pressed and 0.70 or (lit and 0.58 or 0.44)) * a),
            line = theme.u32(colname, (lit and 1.0 or 0.82) * a),
            brackets = false, band = false,
            glow = lit and 1 or false,
            glow_col = theme.u32(colname, 0.30 * a),
            thick = lit and 1.6 or 1.2,
        })
        sf.add_text(dl, (x1 + x2) / 2 - tw / 2, (y1 + y2) / 2 - th / 2 + d,
            theme.u32(lit and 'heading' or 'text', a), label)
        if focused and theme.draw_focus_sf then
            theme.draw_focus_sf(imgui, dl, x1, y1, x2, y2, ui.settings and ui.settings.reduce_motion)
        end
    end
    if opts.tooltip and imgui.IsItemHovered and imgui.IsItemHovered() then imgui.SetTooltip(opts.tooltip) end
    -- 選択枠は自前で描いたので、after_item には「選ばれていない」で渡し、ホバーで選択を移す処理だけ使う
    if not opts.no_focus then after_item(ui, win, id, false) end
    return clicked or activated
end

-- 絵のボタン（0.1.173〜、⚙️・コンパス・トラッカー）。四角いボタンの上に draw(dl, cx, cy, r) で絵を描く。
-- 文字は出さず、マウスを乗せると tooltip。キー・パッドの選択にも入る（W.button と同じ）
function W.icon_button(ui, win, id, draw, opts)
    opts = opts or {}
    local imgui = ui.imgui
    local focused, activated = false, false
    if not opts.no_focus then focused, activated = focus.item(win, id, opts.section, opts.row) end
    local h = 22
    if imgui.GetFrameHeight then
        local ok, v = pcall(imgui.GetFrameHeight)
        if ok and tonumber(v) then h = tonumber(v) end
    end
    local w = math.floor(h * (opts.aspect or 1.25) + 0.5)
    -- small（0.1.189〜、t318）：小さいボタン（☆ など SmallButton）と同じ箱。高さは文字の高さ、幅は like（初めは ☆）の字の幅＋左右の余白。
    -- 文字の大きさに合わせて変わる（☆ と同じ）
    if opts.small then
        local fs
        if imgui.GetFontSize then
            local ok, v = pcall(imgui.GetFontSize)
            if ok and tonumber(v) and tonumber(v) > 0 then fs = tonumber(v) end
        end
        fs = fs or h
        local tw
        if imgui.CalcTextSize then
            local ok, a, b = pcall(imgui.CalcTextSize, opts.like or '☆')
            if ok then
                if type(a) == 'table' then a = a.x or a[1] end
                tw = tonumber(a)
            end
        end
        local padx = 8
        pcall(function ()
            local st = imgui.GetStyle()
            local fp = st and st.FramePadding
            local x = fp and (fp.x or fp[1])
            if tonumber(x) then padx = tonumber(x) end
        end)
        h = fs
        w = math.floor((tw and tw > 0 and tw or fs) + padx * 2 + 0.5)
    end
    local clicked = imgui.Button('##' .. id, { w, h })
    pcall(function ()
        local x1, y1 = imgui.GetItemRectMin()
        local x2, y2 = imgui.GetItemRectMax()
        if type(x1) == 'table' then x1, y1 = x1.x or x1[1], x1.y or x1[2] end
        if type(x2) == 'table' then x2, y2 = x2.x or x2[1], x2.y or x2[2] end
        if x1 and y1 and x2 and y2 then
            local dl = imgui.GetWindowDrawList()
            draw(dl, (x1 + x2) / 2, (y1 + y2) / 2, math.max(4, math.min(x2 - x1, y2 - y1) * 0.36))
        end
    end)
    if opts.tooltip and imgui.IsItemHovered() then imgui.SetTooltip(opts.tooltip) end
    if not opts.no_focus then after_item(ui, win, id, focused) end
    return clicked or activated
end

-- 色付きの名前で、押すと動作する（地図を開くなど）。見た目はボタンではなく文字。
function W.link(ui, win, id, label, opts)
    opts = opts or {}
    local imgui = ui.imgui
    label = tostring(label or '')
    -- no_focus：キー・パッドの選択に入れない（トラッカーのアイテム名のコピーなど、0.1.61〜）
    local focused, activated = false, false
    if not opts.no_focus then focused, activated = focus.item(win, id, opts.section, opts.row) end
    -- 文字リンク：背景の箱（Selectable の Header）は出さない。当たりは文字と同じ大きさ。
    -- 見える文字はあとから（行パスなら縁を先にまとめて）描く。
    local tw, th = theme.measure_text(imgui, label)
    if not tw or tw < 1 then tw = 1 end
    if not th or th < 1 then th = 1 end
    -- 手順・説明のアイテム名の左に、文字の高さの小さなアイコン（読めなければ文字だけ）
    local icon_tex, icon_sz, icon_pad = nil, 0, 0
    do
        local iid = tonumber(opts.item_id)
        if not iid and opts.need and opts.need.item_id then iid = tonumber(opts.need.item_id) end
        if not iid then
            local ids = opts.item_ids or (opts.need and opts.need.item_ids)
            if type(ids) == 'table' and #ids == 1 then iid = tonumber(ids[1]) end
        end
        if iid and not gil.is_gil_id(iid) and opts.kind ~= 'gil' and not (opts.need and gil.is_gil_need(opts.need)) then
            local ok, item_tip = pcall(require, 'src.ui.item_tip')
            if ok and item_tip and item_tip.icon_texture then
                local okt, got = pcall(item_tip.icon_texture, iid)
                if okt and got then
                    icon_tex = got
                    icon_sz = math.max(8, math.floor(th + 0.5))
                    icon_pad = icon_sz + 3
                end
            end
        end
    end
    local bw, bh = tw + icon_pad, math.max(th, icon_sz)
    local okv = pcall(function () imgui.PushStyleVar(theme.C('ImGuiStyleVar_FramePadding'), { 0, 0 }) end)
    local clicked
    if imgui.InvisibleButton then
        clicked = imgui.InvisibleButton(label .. '##' .. id, { bw, bh })
    else
        local hid = W.hide_item_text(imgui)
        clicked = imgui.Button(label .. '##' .. id, { bw, bh })
        W.show_item_text(imgui, hid)
    end
    if okv then pcall(imgui.PopStyleVar, 1) end
    if icon_tex then
        local r = W.item_rect(imgui)
        if r then
            local x1, y1, y2 = r[1], r[2], r[4]
            local iy = y1 + math.max(0, ((y2 - y1) - icon_sz) / 2)
            local dl = imgui.GetWindowDrawList and imgui.GetWindowDrawList()
            if dl and dl.AddImage then
                pcall(dl.AddImage, dl, icon_tex, { x1, iy }, { x1 + icon_sz, iy + icon_sz })
            elseif imgui.Image then
                -- 当たりの上に出せないときはスキップ（カーソルをずらさない）
            end
        end
    end
    W.overlay_item_text(imgui, label, opts.color or 'npc', 'left', icon_pad)
    local hovered = false
    if imgui.IsItemHovered then
        local okh, hv = pcall(imgui.IsItemHovered)
        hovered = okh and hv and true or false
        -- 1.89〜 のツールチップ用フラグ（取れなければ上の結果のまま）
        if not hovered then
            okh, hv = pcall(imgui.IsItemHovered, 128)  -- ImGuiHoveredFlags_AllowWhenBlockedByActiveItem
            if okh and hv then hovered = true end
        end
    end
    -- 0.1.268：品の名前に乗せると説明（日本語を優先）。クリックで正式名称をコピーはそのまま。
    -- 数（所持の内訳）のホバー案内とは重ねない。名前側にコピー案内も重ねない。
    local kind = opts.kind or (opts.need and opts.need.kind)
    local want_item = (opts.need or opts.item_id or opts.item_ids or opts.key_item_id or opts.key_item_ids
        or kind == 'item' or kind == 'key_item')
    if hovered and want_item then
        local ok, item_tip = pcall(require, 'src.ui.item_tip')
        if ok and item_tip and item_tip.show_for_need then
            pcall(item_tip.show_for_need, ui, opts.need or {
                item_id = opts.item_id, item_ids = opts.item_ids,
                key_item_id = opts.key_item_id, key_item_ids = opts.key_item_ids,
                kind = kind, augment = opts.augment,
            })
        end
    elseif opts.tooltip and hovered and imgui.SetTooltip then
        pcall(imgui.SetTooltip, opts.tooltip)
    end
    -- SF：調べる対象・話すNPCのリンクは、色に加えてホバーで下線を出す
    if hovered and theme.is_sf and theme.is_sf() then
        local link_kind = kind
        if not link_kind then
            if opts.color == 'obj' then link_kind = 'obj'
            elseif opts.color == 'npc' then link_kind = 'npc' end
        end
        if link_kind == 'obj' or link_kind == 'object' or link_kind == 'npc' then
            local r = W.item_rect(imgui)
            local dl = imgui.GetWindowDrawList and imgui.GetWindowDrawList()
            if r and dl and dl.AddLine then
                local col = theme.u32(opts.color or (link_kind == 'npc' and 'npc' or 'obj'), 1)
                pcall(dl.AddLine, dl, { r[1] + icon_pad, r[4] - 1 }, { r[3], r[4] - 1 }, col, 1)
            end
        end
    end
    if not opts.no_focus then after_item(ui, win, id, focused) end
    return clicked or activated
end

-- 「発生NPC: Name」のように、前置き＋色付きの名前。click があれば名前を押せる。
-- 戻り値: 名前が押されたか
function W.named(ui, win, id, template, name, opts)
    opts = opts or {}
    local imgui = ui.imgui
    local marked = (template or '{name}'):gsub('{name}', '', 1)
    local pre, post = marked:match('^(.*)(.*)$')
    if not pre then pre, post = '', '' end
    local clicked = false
    W.line_pass(imgui, function ()
        if pre ~= '' then
            if opts.muted ~= false then theme.TextDisabled(imgui, pre) else theme.Text(imgui, pre) end
            imgui.SameLine(0, 0)
        end
        if opts.click then
            clicked = W.link(ui, win, id, name, {
                color = opts.color or 'npc', section = opts.section, row = opts.row,
                tooltip = opts.tooltip,
            })
        else
            theme.TextColored(imgui, theme.col(opts.color or 'npc'), name)
        end
        if post and post ~= '' then
            imgui.SameLine(0, 0)
            if opts.muted ~= false then theme.TextDisabled(imgui, post) else theme.Text(imgui, post) end
        end
    end)
    return clicked
end

--[[
  行。lines = { {text=, muted=bool, color=name, terms=色分けの言葉, spans=色付きの区切り}, ... }
  幅いっぱいのまとまりとして描き、クリック／決定で true
]]

-- 名前リンクに、品のツールチップ用の番号を載せる（0.1.263〜）
local function item_link_opts(piece, base)
    base = base or {}
    if not piece then return base end
    base.kind = base.kind or piece.kind
    if piece.item_id then base.item_id = piece.item_id end
    if piece.item_ids then base.item_ids = piece.item_ids end
    if piece.key_item_id then base.key_item_id = piece.key_item_id end
    if piece.key_item_ids then base.key_item_ids = piece.key_item_ids end
    if piece.augment then base.augment = piece.augment end
    if not base.need then
        local ok, item_tip = pcall(require, 'src.ui.item_tip')
        if ok and item_tip and item_tip.need_from_piece then
            base.need = item_tip.need_from_piece(piece)
        end
    end
    -- 番号が無くても、正式名称があれば名前だけの吹き出しを出す
    if not base.need then
        local name = piece.copy_text or piece.text
        if name and name ~= '' and (piece.kind == 'item' or piece.kind == 'key_item') then
            base.need = { name_ja = name, name_en = name, kind = piece.kind }
        end
    end
    return base
end

function W.row(ui, win, id, lines, opts)
    opts = opts or {}
    local imgui = ui.imgui
    local focused, activated = focus.item(win, id, opts.section, opts.row)
    local avail = imgui.GetContentRegionAvail()
    local term_hit
    imgui.BeginGroup()
    window.push(ui, 'group')
    imgui.PushTextWrapPos(0)
    window.push(ui, 'wrap')
    W.line_pass(imgui, function ()
        for li, l in ipairs(lines) do
            if l.same_line then imgui.SameLine() end
            if l.spans or l.terms then
                local draw_opts = { base = l.color, muted = l.muted }
                if opts.term_click then
                    draw_opts.link = function (piece, act)
                        local tip = opts.tip and opts.tip(act, piece) or nil
                        if not tip and piece and piece.tip then tip = piece.tip end
                        local wid = id .. '_' .. tostring(li) .. '_' .. (piece.kind or 'x') .. '_' .. tostring(piece.key or piece.copy_text or piece.text)
                        if act == 'tip' then
                            W.link(ui, win, wid, piece.text, { color = piece.color or 'text', tooltip = tip, no_focus = true })
                            return false
                        end
                        return W.link(ui, win, wid, piece.text, {
                            color = piece.color or CT.KIND_COLOR[piece.kind] or 'npc',
                            tooltip = tip, no_focus = true,
                            kind = piece.kind,
                            item_id = piece.item_id, item_ids = piece.item_ids,
                            key_item_id = piece.key_item_id, key_item_ids = piece.key_item_ids,
                            need = (package.loaded['src.ui.item_tip'] or require('src.ui.item_tip')).need_from_piece(piece),
                        })
                    end
                    draw_opts.on_linked = function (act, piece)
                        if act == 'tip' then return end
                        term_hit = { act = act, text = piece.copy_text or piece.text, kind = piece.kind }
                    end
                end
                CT.draw_spans(ui, l.spans or CT.spans(l.text, l.terms), draw_opts)
            elseif l.color then
                theme.TextColored(imgui, theme.col(l.color), tostring(l.text or ''))
            elseif l.muted then
                theme.TextDisabled(imgui, tostring(l.text or ''))
            else
                theme.TextWrapped(imgui, tostring(l.text or ''))
            end
        end
    end)
    window.pop(ui, 'wrap')
    imgui.Dummy({ math.max(1, (avail or 200) - 4), 2 })
    window.pop(ui, 'group')
    if term_hit and opts.on_term then opts.on_term(term_hit) end
    local clicked = (opts.click ~= false) and imgui.IsItemClicked(0)
    after_item(ui, win, id, focused)
    -- 名前のコピーなどを押したときは、行全体の選択にしない
    if term_hit then return false, term_hit end
    return clicked or activated
end

-- 文だけの行は窓の幅で折り返す（狭くしても消えない。日本語は一文字ずつ折る）
function W.text(ui, s) CT.wrapped(ui, s, 'text') end
function W.muted(ui, s) CT.wrapped(ui, s, 'muted') end
function W.colored(ui, name, s) CT.wrapped(ui, s, name) end
-- 名前に色を付けた文（terms は colored_text の言葉の一覧）
function W.ctext(ui, s, terms, opts) CT.draw(ui, s, terms, opts) end

-- だいじなものの所持印（緑のチェック／赤のバツ）。文字は使わず形で描く。
function W.draw_key_mark(ui, piece, opts)
    opts = opts or {}
    local poss_ui = require('src.ui.possession_ui')
    local owned = piece and (piece.mark == 'ok')
    local tip = piece and piece.tip or nil
    if opts.tip and piece then
        local t2 = opts.tip('tip', piece)
        if t2 then tip = t2 end
    end
    poss_ui.draw_key_mark(ui, owned, { id = '##kmark_' .. tostring(piece and (piece.key or piece.text) or 'x'), tooltip = tip })
end

-- 色付きの名前が押せる文。戻り値: { act='map'|'copy'|'tip', text=, kind= } または nil
-- コピーするときは piece.copy_text（正式名称）を優先し、数や括弧は含めない。
function W.term_line(ui, win, id, text, terms, opts)
    opts = opts or {}
    local clicked
    CT.draw(ui, text, terms, {
        base = opts.color, muted = opts.muted, wrap = opts.wrap, align = opts.align,
        hang_x = opts.hang_x, tip = opts.tip,
        wrap_width = opts.wrap_width, wrap_pad = opts.wrap_pad,
        link = function (piece, act)
            local tip = opts.tip and opts.tip(act, piece) or nil
            if not tip and piece and piece.tip then tip = piece.tip end
            -- 折り返して下の段に出た名前は、キー・パッドでも上下で移る（0.1.175〜。段ごとに行を分ける）
            local row = opts.row
            if row ~= nil and ui.imgui.GetCursorPosY then
                local okp, cy = pcall(ui.imgui.GetCursorPosY)
                if okp and tonumber(cy) then row = tostring(row) .. '@' .. tostring(math.floor(tonumber(cy) + 0.5)) end
            end
            local wid = id .. '_' .. (piece.kind or 'x') .. '_' .. tostring(piece.key or piece.copy_text or piece.text)
            -- 数や印はコピーしない。乗せて場所を出すだけ。
            if act == 'tip' then
                return W.link(ui, win, wid, piece.text, {
                    color = piece.color or 'text',
                    tooltip = tip, section = opts.section, row = row,
                    no_focus = true,
                }) and false
            end
            return W.link(ui, win, wid, piece.text, item_link_opts(piece, {
                color = piece.color or CT.KIND_COLOR[piece.kind] or 'npc',
                tooltip = tip, section = opts.section, row = row,
                -- focus_acts があれば、その種類の名前だけをキー・パッドで選べる（0.1.61〜）
                no_focus = opts.focus_acts ~= nil and not opts.focus_acts[act],
            }))
        end,
        on_linked = function (act, piece)
            if act == 'tip' then return end
            clicked = { act = act, text = piece.copy_text or piece.text, kind = piece.kind }
        end,
    })
    return clicked
end
function W.sep(ui) ui.imgui.Separator() end

-- 一覧の件と件のあいだの細い線（0.1.263〜）。最後のあとは引かない。余白はほとんど増やさない。
function W.entry_sep(ui)
    local imgui = ui.imgui
    local x, y
    if imgui.GetCursorScreenPos then
        local ok, a, b = pcall(imgui.GetCursorScreenPos)
        if ok then
            if type(a) == 'table' then x, y = tonumber(a.x or a[1]), tonumber(a.y or a[2])
            else x, y = tonumber(a), tonumber(b) end
        end
    end
    local avail = 0
    if imgui.GetContentRegionAvail then
        local ok, a = pcall(imgui.GetContentRegionAvail)
        if ok then
            avail = (type(a) == 'table' and tonumber(a.x or a[1])) or tonumber(a) or 0
        end
    end
    if x and y and avail and avail >= 8 then
        local key = 'border'
        local alpha = 0.40
        if theme.look == 'sf' or (ui.settings and ui.settings.look == 'sf') then
            key, alpha = 'sf_cyan', 0.32
        end
        local dl = imgui.GetWindowDrawList and imgui.GetWindowDrawList()
        if dl and dl.AddLine then
            pcall(dl.AddLine, dl, { x, y + 0.5 }, { x + avail, y + 0.5 }, theme.u32(key, alpha), 1)
        end
    end
    if imgui.Dummy then pcall(imgui.Dummy, { math.max(1, avail or 1), 1 }) end
end
function W.same(ui) ui.imgui.SameLine() end

-- チェックやコンボと同じ高さに揃えるラベル（本の「表示：」「列：」。0.1.200〜）
function W.frame_label(ui, text, disabled)
    local imgui = ui.imgui
    if imgui.AlignTextToFramePadding then pcall(imgui.AlignTextToFramePadding) end
    if disabled then theme.TextDisabled(imgui, text) else theme.Text(imgui, text) end
end

function W.heading(ui, s)
    local imgui = ui.imgui
    theme.TextColored(imgui, theme.col('heading'), s)
    theme.heading_line(imgui)
end


---------------------------------------------------------------------------
-- 数値の設定の1行：名前 ／ 初期値に戻す（↺）／ スライダー ／ － ／ ＋ ／ 値と単位
-- 値は step 刻みに丸め、lo〜hi に収める。初期値と同じときは ↺ を薄くして押せなくする。
-- キー・パッド：スライダーを選んで左右で1刻み、↺ を選んで決定で初期値。
-- マウスの －／＋ でも1刻み（細かい調整用）。
-- 0.1.234〜：ドラッグ中は値をまだ設定に書かない（離したとき確定）。
--   文字サイズを動かすと設定のレイアウトが変わり、つまみがマウスの下からずれて値が暴れるのを防ぐ。
---------------------------------------------------------------------------

function W.snap(v, step, lo, hi)
    v = tonumber(v) or lo
    step = tonumber(step) or 0
    if step > 0 then v = lo + math.floor((v - lo) / step + 0.5) * step end
    v = math.floor(v * 100 + 0.5) / 100
    if v < lo then v = lo elseif v > hi then v = hi end
    return v
end

local function frame_h(imgui)
    local ok, h = pcall(imgui.GetFrameHeight)
    h = ok and tonumber(h) or nil
    return h or 20
end

-- 直前の項目の四角（x1, y1, x2, y2）。測れなければ nil
function W.item_rect(imgui)
    local function xy(a, b)
        if type(a) == 'table' then return a.x or a[1], a.y or a[2] end
        return a, b
    end
    local ok1, a1, b1 = pcall(imgui.GetItemRectMin)
    local ok2, a2, b2 = pcall(imgui.GetItemRectMax)
    if not (ok1 and ok2) then return nil end
    local x1, y1 = xy(a1, b1)
    local x2, y2 = xy(a2, b2)
    x1, y1, x2, y2 = tonumber(x1), tonumber(y1), tonumber(x2), tonumber(y2)
    if not (x1 and y1 and x2 and y2) or x2 <= x1 or y2 <= y1 then return nil end
    return { x1, y1, x2, y2 }
end

-- YunaUI 風の色（桃色のネオン）
local PINK = { 1.00, 0.42, 0.72 }
local function u4(r, g, b, a) return theme.rgba(math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5), a) end

-- ImGui のスライダーの地とつまみを透明にする。戻り値: 積んだ数
function W.hide_slider(imgui)
    local n = 0
    for _, name in ipairs({ 'ImGuiCol_FrameBg', 'ImGuiCol_FrameBgHovered', 'ImGuiCol_FrameBgActive',
                            'ImGuiCol_SliderGrab', 'ImGuiCol_SliderGrabActive' }) do
        if pcall(imgui.PushStyleColor, theme.C(name), { 0, 0, 0, 0 }) then n = n + 1 end
    end
    return n
end

-- 細い暗い溝、左から桃色の帯（両端は丸い）。触っている・選んでいる間だけ白い丸
function W.draw_slider(imgui, r, f, knob)
    local dl = imgui.GetWindowDrawList()
    if not dl then return end
    f = math.max(0, math.min(1, tonumber(f) or 0))
    local x1, x2 = r[1], r[3]
    local h = r[4] - r[2]
    local cy = (r[2] + r[4]) / 2
    local th = math.max(4, math.floor(h * 0.22 + 0.5))
    dl:AddRectFilled({ x1, cy - th / 2 }, { x2, cy + th / 2 }, u4(1, 1, 1, 0.13), th / 2)
    if f > 0 then
        dl:AddRectFilled({ x1, cy - th / 2 }, { math.max(x1 + th, x1 + (x2 - x1) * f), cy + th / 2 }, u4(PINK[1], PINK[2], PINK[3], 1), th / 2)
    end
    if knob then
        local kx = x1 + (x2 - x1) * f
        local kr = math.max(5, h * 0.27)
        dl:AddCircleFilled({ kx, cy + 1 }, kr, u4(0, 0, 0, 0.35), 20)
        dl:AddCircleFilled({ kx, cy }, kr, u4(1, 1, 1, 1), 20)
    end
end

-- カーソルの画面座標
local function cur_xy(imgui)
    local ok, a, b = pcall(imgui.GetCursorScreenPos)
    if not ok then return nil, nil end
    if type(a) == 'table' then return tonumber(a.x or a[1]), tonumber(a.y or a[2]) end
    return tonumber(a), tonumber(b)
end

local function item_bottom(imgui)
    if not imgui.GetItemRectMax then return nil end
    local ok, a, b = pcall(imgui.GetItemRectMax)
    if not ok then return nil end
    if type(a) == 'table' then return tonumber(a.y or a[2]) end
    return tonumber(b)
end

-- 2列フォーム：左に名前（列幅で折り返し）、右の固定位置に操作を置く（0.1.274〜）
-- 戻り値が nil なら従来どおり（名前の直後に操作）
-- 説明のツールチップ（0.1.300〜）。設定の本文と同じ文字の大きさ（設定の文字サイズ・4K の倍率もそのまま）、
-- 幅は全角 30 字ほどか窓の 4 割で折り返す。背景と枠はテーマに合わせる。段落は \n\n で分け、2 段落目は少し淡く
local function fnum(ok, a, b)
    if not ok then return nil, nil end
    if type(a) == 'table' then return tonumber(a.x or a[1]), tonumber(a.y or a[2]) end
    return tonumber(a), tonumber(b)
end
function W.tooltip_wrap_w(font_px, win_w)
    font_px = tonumber(font_px) or 16
    local cap = font_px * 30
    local w = (tonumber(win_w) and win_w > 0) and win_w * 0.40 or cap
    return math.floor(math.min(cap, math.max(font_px * 14, w)) + 0.5)
end
local tooltip_body
function W.tooltip(ui, text)
    if type(text) ~= 'string' or text == '' then return end
    local outline = package.loaded['src.ui.crisp_outline']
    local q = outline and outline.pause_line and outline.pause_line() or nil
    local ok, err = pcall(tooltip_body, ui, text)
    if outline and outline.resume_line then outline.resume_line(q) end
    if not ok then error(err) end
end
tooltip_body = function (ui, text)
    local imgui = ui.imgui
    if not imgui.BeginTooltip then pcall(imgui.SetTooltip, text); return end
    local okf, fs = pcall(imgui.GetFontSize)
    fs = okf and tonumber(fs) or nil
    local ww = select(1, fnum(pcall(imgui.GetWindowSize)))
    local n_col, n_var = 0, 0
    local function col(name, rgba)
        if imgui.PushStyleColor and pcall(imgui.PushStyleColor, theme.C(name), rgba) then n_col = n_col + 1 end
    end
    local function var(name, v, opt)
        if not imgui.PushStyleVar then return end
        local id = opt and theme.C_opt(name) or theme.C(name)
        if id ~= nil and pcall(imgui.PushStyleVar, id, v) then n_var = n_var + 1 end
    end
    local sfl = theme.is_sf and theme.is_sf()
    local bg = sfl and { 0.035, 0.055, 0.08, 0.97 } or (theme.look == 'yunaui' and { 0.068, 0.066, 0.088, 0.97 } or { 0.07, 0.07, 0.09, 0.97 })
    col('ImGuiCol_PopupBg', bg)
    col('ImGuiCol_Border', theme.col(sfl and 'sf_cyan' or 'accent', 0.85))
    local pad = math.floor((fs or 16) * 0.6 + 0.5)
    var('ImGuiStyleVar_WindowPadding', { pad + 2, pad })
    var('ImGuiStyleVar_WindowBorderSize', 1)
    var('ImGuiStyleVar_PopupBorderSize', 1, true)
    var('ImGuiStyleVar_WindowRounding', sfl and 2 or 6)
    var('ImGuiStyleVar_PopupRounding', sfl and 2 or 6, true)
    local ok_b, opened = pcall(imgui.BeginTooltip)
    if ok_b and opened ~= false then
        -- 設定の窓の文字の大きさにそろえる（ツールチップは新しい窓なので、倍率が 1 に戻っている）
        if fs and imgui.SetWindowFontScale then
            pcall(imgui.SetWindowFontScale, 1.0)
            local okb, base = pcall(imgui.GetFontSize)
            base = okb and tonumber(base) or nil
            if base and base > 0 then pcall(imgui.SetWindowFontScale, fs / base) end
        end
        local wrap = W.tooltip_wrap_w(fs, ww)
        local pushed = imgui.PushTextWrapPos and pcall(imgui.PushTextWrapPos, wrap) or false
        local first = true
        for para in (text .. '\n\n'):gmatch('(.-)\n\n') do
            if para ~= '' then
                if not first and imgui.Dummy then pcall(imgui.Dummy, { 1, math.floor((fs or 16) * 0.35) }) end
                -- くっきり（縁取り）は 1 行の前提で描くので、折り返す説明では使わない（ImGui の文字だけ）
                local c = theme.col(first and 'text' or 'muted', 1)
                if imgui.TextColored then pcall(imgui.TextColored, c, para) else pcall(imgui.Text, para) end
                first = false
            end
        end
        if pushed then pcall(imgui.PopTextWrapPos) end
        pcall(imgui.EndTooltip)
    end
    for _ = 1, n_var do pcall(imgui.PopStyleVar, 1) end
    for _ = 1, n_col do pcall(imgui.PopStyleColor, 1) end
end

-- 丸で囲んだ i（0.1.299〜。YunaUI のような説明の印。画像は使わず線で描く）。
-- 乗せると説明（ツールチップ）。戻り値: 乗っているか
function W.info_mark_size(imgui)
    return math.max(12, math.floor(frame_h(imgui) * 0.62 + 0.5))
end
function W.info_mark(ui, id, tip, opts)
    opts = opts or {}
    local imgui = ui.imgui
    local h = frame_h(imgui)
    local d = W.info_mark_size(imgui)
    local x, y = cur_xy(imgui)
    pcall(imgui.InvisibleButton, '##info_' .. tostring(id), { d, h })
    local hov = imgui.IsItemHovered and imgui.IsItemHovered() or false
    if x and y then
        pcall(function ()
            local dl = imgui.GetWindowDrawList()
            local cx, cy, r = x + d / 2, y + h / 2, d / 2 - 0.5
            local col = theme.u32((hov or opts.lit) and 'text' or 'muted', (hov or opts.lit) and 0.95 or 0.70)
            dl:AddCircle({ cx, cy }, r, col, 20, 1.1)
            local u = r / 6
            dl:AddCircleFilled({ cx, cy - u * 2.6 }, math.max(0.9, u * 0.85), col, 8)
            dl:AddLine({ cx, cy - u * 0.9 }, { cx, cy + u * 3.0 }, col, math.max(1.1, u * 1.1))
        end)
    end
    if hov and tip and tip ~= '' then W.tooltip(ui, tip) end
    return hov
end

-- 名前のあとに i を置く（opts.info のとき）。戻り値: 乗っているか
local function label_info(ui, imgui, opts, id)
    if not (opts and opts.info and opts.info ~= '') then return false end
    pcall(imgui.SameLine, 0, 6)
    return W.info_mark(ui, id or opts.row or 'x', opts.info)
end

-- 0.1.298〜（アストラル）：右よせの行。名前は左、操作は箱の右端にそろえる。
-- 操作の幅は前のフレームで測ったもの（はじめは est）。名前は残りの幅で折り返し、操作に重ねない。
-- opts.form_right = true, opts.form_inner = 行の幅, opts.form_rule = 上に薄い線
local ctrl_w_cache = {}
W._ctrl_w_cache = ctrl_w_cache
local function form_start_right(ui, imgui, label, opts, key, est)
    local inner = tonumber(opts.form_inner)
    local sx, sy = cur_xy(imgui)
    if not (inner and inner > 40 and sx and sy) then return nil end
    local gap = tonumber(opts.form_gap) or 12
    if opts.form_rule then
        pcall(function ()
            local dl = imgui.GetWindowDrawList()
            dl:AddLine({ sx, sy + 1 }, { sx + inner, sy + 1 }, theme.u32(theme.is_sf and theme.is_sf() and 'sf_cyan' or 'muted', 0.16), 1)
        end)
        sy = sy + 5
        if imgui.SetCursorScreenPos then pcall(imgui.SetCursorScreenPos, { sx, sy }) end
    end
    key = tostring(key or label or '')
    local cw = tonumber(ctrl_w_cache[key]) or tonumber(est) or 120
    cw = math.max(8, math.min(cw, inner - 40 - gap))
    local lw = math.max(40, inner - cw - gap)
    if imgui.AlignTextToFramePadding then pcall(imgui.AlignTextToFramePadding) end
    label = tostring(label or '')
    local info_hov = false
    if label ~= '' then
        local tw = tonumber((theme.measure_text(imgui, label))) or 0
        -- 0.1.299〜：i の印を置くぶんを残す
        local iw = (opts.info and opts.info ~= '') and (W.info_mark_size(imgui) + 6) or 0
        if tw > lw - iw then
            CT.wrapped(ui, label, 'text', nil, math.max(24, lw - iw))
        else
            imgui.Text(label)
        end
        info_hov = label_info(ui, imgui, opts, key)
    end
    local lb = (label ~= '' and item_bottom(imgui)) or sy
    local cx = math.max(sx + lw + gap, sx + inner - cw)
    if imgui.SetCursorScreenPos then pcall(imgui.SetCursorScreenPos, { cx, sy }) end
    imgui.BeginGroup()
    window.push(ui, 'group')
    -- 0.1.299〜：操作の中の文字（値と単位・#RRGGBB）は折り返さない（パネルの折り返し位置で 2 行にならないように）
    local nowrap = imgui.PushTextWrapPos and pcall(imgui.PushTextWrapPos, -1) or false
    if nowrap then window.push(ui, 'wrap') end
    return { sx = sx, sy = sy, label_bottom = lb, lw = lw, gap = gap, right = true, key = key, ui = ui,
        inner = inner, ctrl_x = cx, nowrap = nowrap, info_hov = info_hov }
end

-- 右よせの操作の組を閉じて、幅を覚える（次のフレームから右端にぴったり）
local function form_ctrl_done(imgui, row)
    if not (row and row.right) or row.closed then return end
    row.closed = true
    if row.nowrap then window.pop(row.ui, 'wrap') end
    window.pop(row.ui, 'group')
    local ok1, a1, b1 = pcall(imgui.GetItemRectMin)
    local ok2, a2, b2 = pcall(imgui.GetItemRectMax)
    local x1 = ok1 and (type(a1) == 'table' and tonumber(a1.x or a1[1]) or tonumber(a1)) or nil
    local x2 = ok2 and (type(a2) == 'table' and tonumber(a2.x or a2[1]) or tonumber(a2)) or nil
    -- 0.1.300〜：値の列を決めている行（スライダー）は、値の文字の幅で動かさない
    if row.fixed_w then
        ctrl_w_cache[row.key] = row.fixed_w
    elseif x1 and x2 and x2 > x1 then
        local w = math.ceil(x2 - x1)
        local old = ctrl_w_cache[row.key]
        if not old or math.abs(old - w) >= 1 then ctrl_w_cache[row.key] = w end
    end
end

local function form_start(ui, imgui, label, opts, key, est)
    opts = opts or {}
    if opts.form_right then return form_start_right(ui, imgui, label, opts, key, est) end
    local lw = tonumber(opts.form_label_w)
    if not lw or lw < 8 then return nil end
    local gap = tonumber(opts.form_gap) or 8
    local sx, sy = cur_xy(imgui)
    if not (sx and sy) then return nil end
    if imgui.AlignTextToFramePadding then pcall(imgui.AlignTextToFramePadding) end
    label = tostring(label or '')
    local tw = tonumber((theme.measure_text(imgui, label))) or 0
    if tw > lw and lw > 8 then
        CT.wrapped(ui, label, 'text', nil, lw)
    else
        imgui.Text(label)
    end
    local lb = item_bottom(imgui) or sy
    if imgui.SetCursorScreenPos then pcall(imgui.SetCursorScreenPos, { sx + lw + gap, sy }) end
    return { sx = sx, sy = sy, label_bottom = lb, lw = lw, gap = gap }
end

local function form_end(imgui, row)
    if not row then return end
    form_ctrl_done(imgui, row)
    if not imgui.SetCursorScreenPos then return end
    local _, cy = cur_xy(imgui)
    local ib = item_bottom(imgui)
    local bottom = row.label_bottom or row.sy
    if cy then bottom = math.max(bottom, cy) end
    if ib then bottom = math.max(bottom, ib) end
    pcall(imgui.SetCursorScreenPos, { row.sx, bottom + 2 })
end

-- 名前が幅に収まるときは1行、収まらないときは折り返して操作は次の行へ（指定幅のときだけ）
local function label_fits_or_wrap(ui, imgui, label, wrap_w, reserve)
    label = tostring(label or '')
    if imgui.AlignTextToFramePadding then pcall(imgui.AlignTextToFramePadding) end
    wrap_w = tonumber(wrap_w)
    reserve = tonumber(reserve) or 0
    if not wrap_w or wrap_w < 40 then
        imgui.Text(label)
        return false
    end
    local tw = select(1, theme.measure_text(imgui, label))
    tw = tonumber(tw) or 0
    if tw + reserve <= wrap_w then
        imgui.Text(label)
        return false
    end
    CT.wrapped(ui, label, 'text', nil, wrap_w)
    return true
end

-- オン・オフの丸いスイッチ（YunaUI 風）。名前の右に置き、行ごと押せる。
-- opts: { section, row, col_x = スイッチを置く位置（名前の列の右）, reduce_motion, wrap_w }
local SWA = {}
function W.switch(ui, win, id, label, on, opts)
    opts = opts or {}
    local imgui = ui.imgui
    local focused, activated = focus.item(win, id, opts.section, opts.row or id)
    imgui.BeginGroup()
    window.push(ui, 'group')
    local h = frame_h(imgui)
    local sh = math.max(12, math.floor(h * 0.72 + 0.5))   -- YunaUI より低め
    local sw = sh * 2
    local form = form_start(ui, imgui, label, opts, win .. '/' .. id, sw)
    local info_hov = form and form.info_hov or false
    if not form then
        local stacked = label_fits_or_wrap(ui, imgui, label, opts.wrap_w, sw + 8)
        if label_info(ui, imgui, opts, win .. '/' .. id) then info_hov = true end
        if not stacked then
            if opts.col_x then
                if not pcall(imgui.SameLine, opts.col_x) then imgui.SameLine() end
            else
                imgui.SameLine()
            end
        end
    end
    local okp, px, py = pcall(imgui.GetCursorScreenPos)
    if okp and type(px) == 'table' then px, py = px.x or px[1], px.y or px[2] end
    local pressed = imgui.InvisibleButton(label .. '##' .. id, { sw, h })
    local hov = imgui.IsItemHovered()
    if form then form_ctrl_done(imgui, form) end
    window.pop(ui, 'group')
    if form then form_end(imgui, form) end
    -- 名前の上を押したときも切り替える（スイッチの上は、スイッチ自身が押した後に返す。二重にしない）
    local row_clicked = (not hov) and (not info_hov) and imgui.IsItemClicked and imgui.IsItemClicked(0) or false
    -- 0.1.299〜：パッドで選んだときも説明を出す
    if opts.info and focused and not info_hov and focus.why(win) ~= 'hover' then W.tooltip(ui, opts.info) end
    -- つまみはゆっくり滑る（動きを減らす設定なら、すぐ）
    local target = on and 1 or 0
    local v = SWA[id] or target
    if opts.reduce_motion then v = target
    else
        local dt = 0.016
        local okio, io = pcall(imgui.GetIO)
        if okio and type(io) == 'table' and tonumber(io.DeltaTime) then dt = tonumber(io.DeltaTime) end
        v = v + (target - v) * math.min(1, dt * 14)
        if math.abs(v - target) < 0.01 then v = target end
    end
    SWA[id] = v
    if tonumber(px) and tonumber(py) then
        pcall(function ()
            local dl = imgui.GetWindowDrawList()
            local x, y = px, py + (h - sh) / 2
            local c0 = { 0.16, 0.15, 0.19 }
            local c1 = { PINK[1] * 0.92, PINK[2] * 0.92, PINK[3] * 0.92 }
            if theme.is_sf and theme.is_sf() then
                c0 = { 0.06, 0.10, 0.14 }
                c1 = { 0.40, 0.90, 1.00 }
            end
            local function mix(i) return c0[i] + (c1[i] - c0[i]) * v end
            dl:AddRectFilled({ x, y }, { x + sw, y + sh }, u4(mix(1), mix(2), mix(3), 1), sh / 2)
            dl:AddRect({ x - 0.5, y - 0.5 }, { x + sw + 0.5, y + sh + 0.5 }, u4(0, 0, 0, 0.40), sh / 2 + 0.5, 0, 1.2)
            dl:AddRect({ x, y }, { x + sw, y + sh }, u4(1, 1, 1, 0.10 * (1 - v)), sh / 2, 0, 1)
            local m = math.max(2, sh * 0.12)
            local kh = sh - m * 2
            local kw = kh * 28 / 21
            local kx = x + m + (sw - m * 2 - kw) * v
            local ky = y + m
            dl:AddRectFilled({ kx, ky + 1.5 }, { kx + kw, ky + kh + 1.5 }, u4(0, 0, 0, 0.30), kh / 2)
            local kc = hov and 1.0 or 0.95
            dl:AddRectFilled({ kx, ky }, { kx + kw, ky + kh }, u4(kc, kc, kc, 1), kh / 2)
        end)
    end
    after_item(ui, win, id, focused)
    return pressed or row_clicked or activated
end

-- 四角の印と名前（■ 出す／▢ 隠す）。印はフォントに頼らず自分で描く。
local function chip_metrics(imgui)
    local h = frame_h(imgui)
    local sq = math.max(8, math.floor(h * 0.5 + 0.5))
    return h, sq, math.floor(sq * 0.5 + 0.5)
end
local function text_width(imgui, s)
    local ok, a = pcall(imgui.CalcTextSize, s)
    if not ok then return #s * 7 end
    if type(a) == 'table' then a = a.x or a[1] end
    return tonumber(a) or #s * 7
end
function W.check_chip_width(imgui, label)
    local _, sq, gap = chip_metrics(imgui)
    return sq + gap + text_width(imgui, label) + 12
end
function W.check_chip(ui, win, id, label, on, opts)
    opts = opts or {}
    local imgui = ui.imgui
    local focused, activated = focus.item(win, id, opts.section, opts.row or id)
    local h, sq, gap = chip_metrics(imgui)
    local okp, px, py = pcall(imgui.GetCursorScreenPos)
    if okp and type(px) == 'table' then px, py = px.x or px[1], px.y or px[2] end
    imgui.BeginGroup()
    window.push(ui, 'group')
    imgui.Dummy({ sq + gap, h })
    imgui.SameLine(0, 0)
    if imgui.AlignTextToFramePadding then pcall(imgui.AlignTextToFramePadding) end
    if on then imgui.TextColored(theme.col('text'), label) else imgui.TextDisabled(label) end
    window.pop(ui, 'group')
    local hov = imgui.IsItemHovered()
    local clicked = imgui.IsItemClicked and imgui.IsItemClicked(0) or false
    if hov and opts.tooltip then imgui.SetTooltip(opts.tooltip) end
    if tonumber(px) and tonumber(py) then
        pcall(function ()
            local dl = imgui.GetWindowDrawList()
            local x, y = px + 1, py + (h - sq) / 2
            local yuna = theme.look == 'yunaui'
            local r = yuna and 2 or 1
            if on then
                local c = yuna and theme.CAPSULE.pink or theme.palette.accent
                local u = theme.rgba(math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255), 1)
                dl:AddRectFilled({ x, y }, { x + sq, y + sq }, u, r)
            else
                dl:AddRect({ x + 0.5, y + 0.5 }, { x + sq - 0.5, y + sq - 0.5 }, theme.u32('muted', hov and 1.0 or 0.8), r, 0, 1.5)
            end
        end)
    end
    after_item(ui, win, id, focused)
    return clicked or activated
end

-- 色の見本：ゲームと同じ黒い地に、見本の文字を設定の色で（グラデーションなら一文字ずつ）。右に #RRGGBB
-- c1, c2 は {r, g, b}（0〜255）。c2 が nil なら単色
-- 0.1.315〜：c1/c2 の 4 番目（0〜255）は不透明度。opts.dir == 'down' なら上から下へ（横に帯を重ねて描く）
function W.color_preview(ui, sample, c1, c2, opts)
    opts = opts or {}
    local imgui = ui.imgui
    sample = tostring(sample or '')
    local chars = {}
    for ch in sample:gmatch('[%z\1-\127\194-\244][\128-\191]*') do chars[#chars + 1] = ch end
    local function a_of(c) return (tonumber(c and c[4]) or 255) / 255 end
    local function at(t)
        if not c2 then return { c1[1], c1[2], c1[3], a_of(c1) } end
        local a1, a2 = a_of(c1), a_of(c2)
        return { c1[1] + (c2[1] - c1[1]) * t, c1[2] + (c2[2] - c1[2]) * t, c1[3] + (c2[3] - c1[3]) * t, a1 + (a2 - a1) * t }
    end
    if imgui.AlignTextToFramePadding then pcall(imgui.AlignTextToFramePadding) end
    local okp, px, py = pcall(imgui.GetCursorScreenPos)
    if okp and type(px) == 'table' then px, py = px.x or px[1], px.y or px[2] end
    local tw = text_width(imgui, sample)
    local h = frame_h(imgui)
    if tonumber(px) and tonumber(py) then
        pcall(function ()
            local dl = imgui.GetWindowDrawList()
            dl:AddRectFilled({ px - 6, py - 2 }, { px + tw + 6, py + h + 2 }, theme.rgba(0, 0, 0, 0.80), 4)
        end)
    end
    local drawn_down = false
    if c2 and opts.dir == 'down' and tonumber(px) and tonumber(py) and #chars > 0 then
        -- 上から下：同じ文を 8 本の横の帯に切って、帯ごとの色で重ねる
        drawn_down = pcall(function ()
            local dl = imgui.GetWindowDrawList()
            local okh, th = pcall(imgui.GetTextLineHeight)
            th = (okh and tonumber(th)) or (h * 0.7)
            local ty = py + math.max(0, (h - th) / 2)
            local n = 8
            for k = 0, n - 1 do
                local c = at((k + 0.5) / n)
                dl:PushClipRect({ px, ty + th * k / n }, { px + tw, ty + th * (k + 1) / n }, true)
                local okt = pcall(function () dl:AddText({ px, ty }, theme.rgba(c[1], c[2], c[3], c[4]), sample) end)
                dl:PopClipRect()
                if not okt then error('no AddText') end
            end
            imgui.Dummy({ tw, th })
        end)
    end
    if not drawn_down then
        for i, ch in ipairs(chars) do
            if i > 1 then imgui.SameLine(0, 0) end
            local c = (c2 and opts.dir == 'down') and at(0) or at((#chars <= 1) and 0 or (i - 1) / (#chars - 1))
            imgui.TextColored({ c[1] / 255, c[2] / 255, c[3] / 255, c[4] }, ch)
        end
    end
    imgui.SameLine(0, 18)
    local function hx(c)
        return string.format('#%02X%02X%02X', math.floor(c[1] + 0.5), math.floor(c[2] + 0.5), math.floor(c[3] + 0.5))
    end
    local hex = hx(c1)
    if c2 then hex = hex .. ((opts.dir == 'down') and ' ↓ ' or ' → ') .. hx(c2) end
    -- 0.1.317〜：透明度は 1 つなので、色ごとではなく最後に 1 回だけ
    local clear = tonumber(opts.clear)
    if clear and clear > 0 then
        local label = (ui.t and ui.t('settings.color_clear')) or 'Transparency'
        hex = hex .. string.format('  %s %d%%', label, math.floor(clear * 100 + 0.5))
    end
    imgui.TextDisabled(hex)
end

-- 自前の「初期値に戻す」印（時計回りの円弧と矢じり ↻）。字形に頼らない（フォントに ↻ が無いことがある）
-- ImGui は Y が下向きなので、角の増え方向が画面上の時計回りになる。
local function draw_reset_icon(imgui, x, y, size, col)
    local dl = imgui.GetWindowDrawList and imgui.GetWindowDrawList()
    if not dl then return end
    local cx, cy = x + size / 2, y + size / 2
    local r = size * 0.30
    -- 右やや下から時計回りに、上で終わる（右上を開け、矢じりは上で右向き）
    local a0, a1 = math.pi * 0.12, math.pi * 1.52
    local drawn = pcall(function ()
        dl:PathClear()
        dl:PathArcTo({ cx, cy }, r, a0, a1, 16)
        local ok = pcall(function () dl:PathStroke(col, 0, 1.6) end)
        if not ok then dl:PathStroke(col, false, 1.6) end
    end)
    if not drawn then
        pcall(function () dl:AddCircle({ cx, cy }, r, col, 16, 1.6) end)
    end
    -- 矢じり（円弧の終わりの接線方向へ）
    local tx, ty = -math.sin(a1), math.cos(a1)
    local nx, ny = -ty, tx
    local ex = cx + r * math.cos(a1)
    local ey = cy + r * math.sin(a1)
    local s = size * 0.18
    local tipx, tipy = ex + tx * s * 0.85, ey + ty * s * 0.85
    local bx, by = ex - tx * s * 0.25, ey - ty * s * 0.25
    pcall(function ()
        dl:AddTriangleFilled(
            { tipx, tipy },
            { bx + nx * s * 0.7, by + ny * s * 0.7 },
            { bx - nx * s * 0.7, by - ny * s * 0.7 },
            col)
    end)
end

-- 初期値に戻すボタン（↻）。同じ行に置く。初期値のときは薄くて押せない。
-- opts: { section, row, tooltip, at_default, no_focus }
function W.reset_button(ui, win, id, opts)
    opts = opts or {}
    local imgui = ui.imgui
    local at_default = opts.at_default == true
    local focused, activated = false, false
    if not opts.no_focus then focused, activated = focus.item(win, id, opts.section, opts.row) end
    local h = frame_h(imgui)
    local okp, px, py = pcall(imgui.GetCursorScreenPos)
    local pressed = imgui.InvisibleButton('##' .. id, { h, h })
    local hovered = imgui.IsItemHovered()
    if okp and type(px) == 'table' then px, py = px.x or px[1], px.y or px[2] end
    if px and py then
        if hovered and not at_default then
            pcall(function ()
                imgui.GetWindowDrawList():AddRectFilled({ px, py }, { px + h, py + h }, theme.u32('accent', 0.18), 4)
            end)
        end
        draw_reset_icon(imgui, px, py, h, theme.u32(at_default and 'muted' or 'text', at_default and 0.35 or 0.95))
    end
    local tip = opts.tooltip
    if tip and (hovered or focused) and imgui.SetTooltip then pcall(imgui.SetTooltip, tip) end
    if not opts.no_focus then after_item(ui, win, id, focused) end
    return ((pressed or activated) and not at_default) and true or false
end

-- opts: { step, lo, hi, default, text = function(v) → 表示, section, label_w, slider_w, tooltip_reset }
-- 戻り値: changed
-- ドラッグ中の仮の値（窓と項目ごと）。離すまで tbl には書かない
local slider_drag = {}

function W.slider(ui, win, id, label, tbl, key, opts)
    local imgui = ui.imgui
    local step, lo, hi = opts.step or 1, opts.lo or 0, opts.hi or 1
    local def = opts.default
    local v = W.snap(tbl[key], step, lo, hi)
    if v ~= tbl[key] then tbl[key] = v end
    local committed = v
    local changed = false

    -- 名前（左の列をそろえる）。フォーム指定時は右の操作位置を固定
    -- 0.1.298〜 右よせ：スライダーは行の幅の 6 割まで（名前の場所を残す）
    local right_w
    if opts.form_right and tonumber(opts.form_inner) then
        local fh = frame_h(imgui)
        local vw = tonumber(opts.form_value_w) or 0
        local reserved = fh + 52 + math.max(vw, 8) + 32
        if tonumber(opts.form_slider_w) then
            -- 0.1.300〜：箱で決めた幅（名前の列と操作のあいだを埋める。箱の中の行はみな同じ）
            right_w = math.max(24, math.floor(tonumber(opts.form_slider_w)))
        else
            right_w = math.max(48, math.min(opts.slider_w or 120, tonumber(opts.form_inner) * 0.62 - reserved))
        end
    end
    local form = form_start(ui, imgui, label, opts, win .. '/' .. id,
        right_w and (frame_h(imgui) + right_w + 52 + math.max(tonumber(opts.form_value_w) or 0, 8) + 32) or nil)
    if not form then
        local stacked = label_fits_or_wrap(ui, imgui, label, opts.wrap_w, (opts.slider_w or 160) + 90)
        if not stacked then
            if opts.label_w then
                if not pcall(imgui.SameLine, opts.label_w) then imgui.SameLine() end
            else
                imgui.SameLine()
            end
        end
    end

    -- 初期値に戻す
    local h = frame_h(imgui)
    local at_default = (def == nil) or (math.abs(v - def) < 1e-6)
    local rid = id .. '_reset'
    local rfocused, ractivated = focus.item(win, rid, opts.section, opts.row or id)
    local okp, px, py = pcall(imgui.GetCursorScreenPos)
    local pressed = imgui.InvisibleButton('##' .. rid, { h, h })
    local hovered = imgui.IsItemHovered()
    if okp and type(px) == 'table' then px, py = px.x or px[1], px.y or px[2] end
    if px and py then
        if hovered and not at_default then
            pcall(function ()
                imgui.GetWindowDrawList():AddRectFilled({ px, py }, { px + h, py + h }, theme.u32('accent', 0.18), 4)
            end)
        end
        draw_reset_icon(imgui, px, py, h, theme.u32(at_default and 'muted' or 'text', at_default and 0.35 or 0.95))
    end
    if hovered and opts.tooltip_reset then imgui.SetTooltip(opts.tooltip_reset) end
    after_item(ui, win, rid, rfocused)
    local drag_key = tostring(win) .. '/' .. tostring(id)
    if (pressed or ractivated) and not at_default then
        v = def
        changed = true
        slider_drag[drag_key] = nil
    end
    imgui.SameLine()

    -- スライダー（中の文字は出さず、右に値を出す）
    local sfocused = focus.item(win, id, opts.section, opts.row or id, true)
    if slider_drag[drag_key] ~= nil then v = slider_drag[drag_key] end
    local buf = { v }
    local w = opts.slider_w or 160
    local value_w = tonumber(opts.form_value_w) or 0
    if right_w then
        w = right_w
    elseif form and tonumber(opts.form_control_w) then
        -- リセット・－／＋・値の幅を残して、スライダーを列の中に収める
        local reserved = frame_h(imgui) + 8 + 52 + 8 + math.max(value_w, 8)
        w = math.max(48, math.min(w, tonumber(opts.form_control_w) - reserved))
    elseif opts.wrap_w and tonumber(opts.wrap_w) then
        w = math.min(w, math.max(48, tonumber(opts.wrap_w) - 90))
    end
    if not pcall(imgui.SetNextItemWidth, w) then pcall(imgui.PushItemWidth, w); pcall(imgui.PopItemWidth) end
    -- YunaUI 風：ImGui のスライダーは透明にして動きはそのまま使い、上に細い溝と桃色の帯を描く
    local yuna = theme.look == 'yunaui'
    local hidden = yuna and W.hide_slider(imgui) or 0
    local sok, moved = pcall(imgui.SliderFloat, '##' .. id, buf, lo, hi, '')
    if hidden > 0 then pcall(imgui.PopStyleColor, hidden) end
    local srect = yuna and W.item_rect(imgui) or nil
    local s_hov = yuna and imgui.IsItemHovered() or false
    -- いまつまみをドラッグしているか（設定の文字サイズをその場で変えないための判定）
    local active = false
    do
        local oka, a = pcall(function ()
            return imgui.IsItemActive and imgui.IsItemActive()
        end)
        active = oka and a and true or false
    end
    local s_act = yuna and active or false
    if sok and moved and tonumber(buf[1]) then
        local nv = W.snap(buf[1], step, lo, hi)
        if active then
            -- ドラッグ中は見た目だけ動かし、設定（設定の文字サイズを含む）にはまだ書かない
            slider_drag[drag_key] = nv
            v = nv
        else
            -- クリックやテスト、または離したフレーム：ここで確定
            slider_drag[drag_key] = nil
            if nv ~= committed then v = nv; changed = true end
        end
    elseif active then
        if slider_drag[drag_key] ~= nil then v = slider_drag[drag_key] end
    elseif slider_drag[drag_key] ~= nil then
        local nv = W.snap(slider_drag[drag_key], step, lo, hi)
        slider_drag[drag_key] = nil
        if nv ~= committed then v = nv; changed = true end
    end
    after_item(ui, win, id, sfocused)
    local dir = focus.take_adjust(win, id)
    if dir then
        slider_drag[drag_key] = nil
        local nv = W.snap(v + dir * step, step, lo, hi)
        if nv ~= v then v = nv; changed = true end
    end
    if srect then
        pcall(W.draw_slider, imgui, srect, (v - lo) / math.max(1e-9, hi - lo), s_hov or s_act or sfocused)
    end
    -- －／＋（マウスの細かい調整。パッドはスライダー上の左右で同じ刻み）
    imgui.SameLine()
    local tip_minus, tip_plus
    if ui.t then
        tip_minus = ui.t('settings.step_minus')
        tip_plus = ui.t('settings.step_plus')
        if tip_minus == 'settings.step_minus' then tip_minus = nil end
        if tip_plus == 'settings.step_plus' then tip_plus = nil end
    end
    if W.button(ui, win, id .. '_minus', '－', {
        small = true, no_focus = true, disabled = (v <= lo + 1e-9), tooltip = tip_minus,
    }) then
        slider_drag[drag_key] = nil
        local nv = W.snap(v - step, step, lo, hi)
        if nv ~= v then v = nv; changed = true end
    end
    imgui.SameLine()
    if W.button(ui, win, id .. '_plus', '＋', {
        small = true, no_focus = true, disabled = (v >= hi - 1e-9), tooltip = tip_plus,
    }) then
        slider_drag[drag_key] = nil
        local nv = W.snap(v + step, step, lo, hi)
        if nv ~= v then v = nv; changed = true end
    end
    imgui.SameLine()
    local vtext = opts.text and opts.text(v) or tostring(v)
    -- 0.1.300〜：右よせの行は、値の列の幅を決めて（無ければ「-128 px」の幅）その中で右にそろえる。
    -- 操作のかたまりの幅＝値の前までの幅＋値の列の幅（値の文字の幅は入れない）なので、どの値でも位置が同じ
    if form and form.right then
        if value_w <= 8 then
            value_w = math.ceil((tonumber((theme.measure_text(imgui, '-128 px'))) or 48) + 4)
        end
        local vx, vy = cur_xy(imgui)
        if vx and form.ctrl_x then form.fixed_w = math.ceil(vx - form.ctrl_x + value_w) end
        -- 0.1.301〜：値は位置を直に決めて置く（Dummy で詰めない）。右端 R＝値の列の右。
        -- 単位があれば単位を R に右よせし、数はそのすぐ左に右よせ（同じ単位なら単位も数も右端がそろう）
        if vx and vy and imgui.SetCursorScreenPos then
            local R = vx + value_w
            local num, uw = tostring(vtext):match('^(.-)%s+(%S+)$')
            local function put(x, s)
                pcall(imgui.SetCursorScreenPos, { math.floor(x + 0.5), vy })
                if yuna then imgui.TextColored({ 1, 1, 1, 0.70 }, s) else imgui.Text(s) end
            end
            if num and num ~= '' then
                local w_u = tonumber((theme.measure_text(imgui, uw))) or 0
                local w_n = tonumber((theme.measure_text(imgui, num))) or 0
                local w_sp = tonumber((theme.measure_text(imgui, ' '))) or 4
                local ux = R - w_u
                put(math.max(vx, ux - w_sp - w_n), num)
                imgui.SameLine(0, 0)
                put(ux, uw)
            else
                local tw = tonumber((theme.measure_text(imgui, vtext))) or 0
                put(math.max(vx, R - tw), vtext)
            end
            form.value_done = true
        end
    end
    if form and form.value_done then
        -- 置いた
    elseif value_w > 8 then
        local tw = tonumber((theme.measure_text(imgui, vtext))) or 0
        local pad = math.max(0, value_w - tw)
        if pad > 0 and imgui.Dummy then
            pcall(imgui.Dummy, { pad, 1 })
            imgui.SameLine(0, 0)
        end
    end
    if not (form and form.value_done) then
        if yuna then
            imgui.TextColored({ 1, 1, 1, 0.70 }, vtext)
        else
            imgui.Text(vtext)
        end
    end
    if form then form_end(imgui, form) end

    if changed then
        tbl[key] = v
        if ui.mark_settings_dirty then ui.mark_settings_dirty() end
    end
    return changed
end


---------------------------------------------------------------------------
-- 色えらび（VanaCore のゲームの設定の色の行のような形を、こちらで組み直したもの）
--   行：名前・↺・色の見本と #RRGGBB。押す（決定）と色の窓が開く。
--   色の窓：あざやかさと明るさの四角、色合いの縦の帯、大きな見本、R/G/B の数、#RRGGBB の入力、ボタン。
---------------------------------------------------------------------------
function W.rgb_to_hsv(c)
    local r, g, b = (c[1] or 0) / 255, (c[2] or 0) / 255, (c[3] or 0) / 255
    local mx, mn = math.max(r, g, b), math.min(r, g, b)
    local d = mx - mn
    local h = 0
    if d > 1e-9 then
        if mx == r then h = ((g - b) / d) % 6
        elseif mx == g then h = (b - r) / d + 2
        else h = (r - g) / d + 4 end
        h = h / 6
    end
    local s = (mx > 1e-9) and (d / mx) or 0
    return h, s, mx
end

function W.hsv_to_rgb(h, s, v)
    h = (h or 0) % 1
    local i = math.floor(h * 6)
    local f = h * 6 - i
    local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
    local r, g, b
    i = i % 6
    if i == 0 then r, g, b = v, t, p
    elseif i == 1 then r, g, b = q, v, p
    elseif i == 2 then r, g, b = p, v, t
    elseif i == 3 then r, g, b = p, q, v
    elseif i == 4 then r, g, b = t, p, v
    else r, g, b = v, p, q end
    return { math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5) }
end

function W.hex(c)
    return string.format('#%02X%02X%02X', c[1] or 0, c[2] or 0, c[3] or 0)
end

-- '#A1209E' / 'a1209e' → {161, 32, 158}。読めなければ nil
function W.parse_hex(sx)
    sx = tostring(sx or ''):gsub('^%s*#?', ''):gsub('%s+$', '')
    if not sx:match('^%x%x%x%x%x%x$') then return nil end
    return { tonumber(sx:sub(1, 2), 16), tonumber(sx:sub(3, 4), 16), tonumber(sx:sub(5, 6), 16) }
end

-- 0.1.315〜：#RRGGBBAA（8 桁）も読む。色 {r,g,b} と不透明度（0〜1、6 桁なら nil）
function W.parse_hex_a(sx)
    local t = tostring(sx or ''):gsub('^%s*#?', ''):gsub('%s+$', '')
    if t:match('^%x%x%x%x%x%x%x%x$') then
        return { tonumber(t:sub(1, 2), 16), tonumber(t:sub(3, 4), 16), tonumber(t:sub(5, 6), 16) },
            math.floor(tonumber(t:sub(7, 8), 16) / 255 * 100 + 0.5) / 100
    end
    return W.parse_hex(t), nil
end

-- 0.1.315〜：不透明度の見本の地（白と灰の市松）
local function checker(dl, x1, y1, x2, y2, cell)
    cell = cell or 5
    pcall(function ()
        dl:AddRectFilled({ x1, y1 }, { x2, y2 }, theme.rgba(200, 200, 200, 1))
        local row = 0
        local y = y1
        while y < y2 do
            local x = x1 + ((row % 2 == 1) and cell or 0)
            while x < x2 do
                dl:AddRectFilled({ x, y }, { math.min(x + cell, x2), math.min(y + cell, y2) }, theme.rgba(120, 120, 120, 1))
                x = x + cell * 2
            end
            y = y + cell
            row = row + 1
        end
    end)
end
W._checker = checker

local function u4c(c, a) return theme.rgba(c[1], c[2], c[3], a or 1) end

-- 四角に色を塗る。左上・右上・右下・左下の色（{r,g,b,a} 0〜255 と 0〜1）。
-- AddRectFilledMultiColor が無ければ、小さな升目で塗る
local function multi(dl, x1, y1, x2, y2, ul, ur, dr, dl_)
    local ok = pcall(function ()
        dl:AddRectFilledMultiColor({ x1, y1 }, { x2, y2 }, u4c(ul, ul[4]), u4c(ur, ur[4]), u4c(dr, dr[4]), u4c(dl_, dl_[4]))
    end)
    if ok then return end
    local n = 12
    local function mix(a, b, t) return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, a[4] + (b[4] - a[4]) * t } end
    for i = 0, n - 1 do
        for j = 0, n - 1 do
            local tx, ty = (i + 0.5) / n, (j + 0.5) / n
            local c = mix(mix(ul, ur, tx), mix(dl_, dr, tx), ty)
            local cx = { math.floor(c[1] + 0.5), math.floor(c[2] + 0.5), math.floor(c[3] + 0.5) }
            pcall(function ()
                dl:AddRectFilled({ x1 + (x2 - x1) * i / n, y1 + (y2 - y1) * j / n },
                    { x1 + (x2 - x1) * (i + 1) / n + 0.5, y1 + (y2 - y1) * (j + 1) / n + 0.5 }, u4c(cx, c[4]))
            end)
        end
    end
end

local hex_bufs = {}

-- 色の窓の中身。p は focus の picker（h, s, v）。戻り値: 'done' | 'cancel' | 'default' | nil
local function picker_body(ui, id, p, def)
    local imgui, t = ui.imgui, ui.t
    local h = frame_h(imgui)
    local size = math.floor(h * 7)
    local bar_w = math.floor(h * 0.9)
    local result
    local function xy()
        local okp, px, py = pcall(imgui.GetCursorScreenPos)
        if okp and type(px) == 'table' then px, py = px.x or px[1], px.y or px[2] end
        return tonumber(px) or 0, tonumber(py) or 0
    end
    local function mouse()
        local okm, mx, my = pcall(imgui.GetMousePos)
        if okm and type(mx) == 'table' then mx, my = mx.x or mx[1], mx.y or mx[2] end
        return tonumber(mx), tonumber(my)
    end
    local dl = imgui.GetWindowDrawList()
    -- あざやかさ（左右）と明るさ（上下）の四角
    local x0, y0 = xy()
    imgui.InvisibleButton('##sv_' .. id, { size, size })
    if imgui.IsItemActive() then
        local mx, my = mouse()
        if mx and my then
            p.s = math.max(0, math.min(1, (mx - x0) / size))
            p.v = math.max(0, math.min(1, 1 - (my - y0) / size))
            p.moved = true
        end
    end
    local hue = W.hsv_to_rgb(p.h, 1, 1)
    pcall(function ()
        multi(dl, x0, y0, x0 + size, y0 + size, { 255, 255, 255, 1 }, { hue[1], hue[2], hue[3], 1 }, { hue[1], hue[2], hue[3], 1 }, { 255, 255, 255, 1 })
        multi(dl, x0, y0, x0 + size, y0 + size, { 0, 0, 0, 0 }, { 0, 0, 0, 0 }, { 0, 0, 0, 1 }, { 0, 0, 0, 1 })
        dl:AddRect({ x0, y0 }, { x0 + size, y0 + size }, theme.rgba(255, 255, 255, 0.15), 0, 0, 1)
        local cx, cy = x0 + p.s * size, y0 + (1 - p.v) * size
        dl:AddCircle({ cx, cy }, 6, theme.rgba(0, 0, 0, 0.8), 16, 3)
        dl:AddCircle({ cx, cy }, 6, theme.rgba(255, 255, 255, 1), 16, 1.5)
    end)
    -- 色合いの縦の帯
    imgui.SameLine(0, 10)
    local bx, by = xy()
    imgui.InvisibleButton('##hue_' .. id, { bar_w, size })
    if imgui.IsItemActive() then
        local _, my = mouse()
        if my then p.h = math.max(0, math.min(0.9999, (my - by) / size)); p.moved = true end
    end
    pcall(function ()
        for k = 0, 5 do
            local a, b = W.hsv_to_rgb(k / 6, 1, 1), W.hsv_to_rgb((k + 1) / 6, 1, 1)
            local ya, yb = by + size * k / 6, by + size * (k + 1) / 6
            multi(dl, bx, ya, bx + bar_w, yb + 0.5, { a[1], a[2], a[3], 1 }, { a[1], a[2], a[3], 1 }, { b[1], b[2], b[3], 1 }, { b[1], b[2], b[3], 1 })
        end
        local hy = by + p.h * size
        dl:AddRect({ bx - 2, hy - 3 }, { bx + bar_w + 2, hy + 3 }, theme.rgba(255, 255, 255, 1), 2, 0, 2)
    end)
    -- 大きな見本と、R/G/B の数、#RRGGBB
    local c = W.hsv_to_rgb(p.h, p.s, p.v)
    local alpha_on = type(p.a) == 'number'
    imgui.SameLine(0, 14)
    imgui.BeginGroup()
    window.push(ui, 'group')
    local px, py = xy()
    imgui.Dummy({ h * 3, h * 2 })
    if alpha_on then checker(dl, px, py, px + h * 3, py + h * 2, math.max(3, math.floor(h * 0.3))) end
    pcall(function ()
        dl:AddRectFilled({ px, py }, { px + h * 3, py + h * 2 }, u4c(c, alpha_on and p.a or 1), alpha_on and 0 or 6)
        if p.orig then
            -- 下半分に開く前の色（くらべる用）
            dl:AddRectFilled({ px, py + h * 1.3 }, { px + h * 3, py + h * 2 }, u4c(p.orig, 1), 6)
        end
        dl:AddRect({ px, py }, { px + h * 3, py + h * 2 }, theme.rgba(255, 255, 255, 0.25), 6, 0, 1)
    end)
    imgui.TextDisabled(string.format('R %d', c[1]))
    imgui.TextDisabled(string.format('G %d', c[2]))
    imgui.TextDisabled(string.format('B %d', c[3]))
    -- 0.1.318〜：p.clear のときは「透明度」（0% 透けない、100% 見えない）として見せる。中の p.a は不透明の量のまま
    local clear_on = alpha_on and p.clear == true
    if alpha_on then
        if clear_on then
            imgui.TextDisabled(t('color.clear', { v = math.floor((1 - p.a) * 100 + 0.5) }))
        else
            imgui.TextDisabled(string.format('A %d%%', math.floor(p.a * 100 + 0.5)))
        end
    end
    -- 0.1.318〜：透明度の帯のときは 8 桁の入力は出さない（AA は不透明の量で、透明度と逆向きになるため）
    local hex8 = alpha_on and not clear_on
    local function hex_now()
        if hex8 then return W.hex(c) .. string.format('%02X', math.floor(p.a * 255 + 0.5)) end
        return W.hex(c)
    end
    local buf = hex_bufs[id]
    if not buf or (p.moved and not buf.active) then buf = { hex_now() }; hex_bufs[id] = buf end
    pcall(imgui.SetNextItemWidth, h * 4.6)
    local changed = false
    local okin, res = pcall(imgui.InputText, '##hex_' .. id, buf, hex8 and 10 or 8)
    if okin and res then changed = true end
    buf.active = imgui.IsItemActive and imgui.IsItemActive() or false
    ui.text_active = ui.text_active or buf.active
    if changed then
        local nc, na = W.parse_hex_a(buf[1])
        if nc then p.h, p.s, p.v = W.rgb_to_hsv(nc); p.moved = false end
        if nc and na and hex8 then p.a = na end
    end
    window.pop(ui, 'group')
    -- 0.1.315〜：色そのものの不透明度の帯（左が透明、右が不透明）。市松の上に今の色で
    if alpha_on then
        local ax, ay = xy()
        local aw = size + 10 + bar_w
        local ah = math.max(10, math.floor(h * 0.7))
        imgui.InvisibleButton('##alpha_' .. id, { aw, ah })
        if imgui.IsItemActive() then
            local mx = mouse()
            if mx then
                local a = math.max(0, math.min(1, (mx - ax) / aw))
                -- 透明度の帯は左が 0%（透けない）、右が 100%（見えない）
                if clear_on then a = 1 - a end
                p.a = math.floor(a * 100 + 0.5) / 100
                p.moved = true
            end
        end
        checker(dl, ax, ay, ax + aw, ay + ah, math.max(3, math.floor(ah / 2)))
        pcall(function ()
            if clear_on then
                multi(dl, ax, ay, ax + aw, ay + ah, { c[1], c[2], c[3], 1 }, { c[1], c[2], c[3], 0 }, { c[1], c[2], c[3], 0 }, { c[1], c[2], c[3], 1 })
            else
                multi(dl, ax, ay, ax + aw, ay + ah, { c[1], c[2], c[3], 0 }, { c[1], c[2], c[3], 1 }, { c[1], c[2], c[3], 1 }, { c[1], c[2], c[3], 0 })
            end
            dl:AddRect({ ax, ay }, { ax + aw, ay + ah }, theme.rgba(255, 255, 255, 0.25), 0, 0, 1)
            local kx = ax + (clear_on and (1 - p.a) or p.a) * aw
            dl:AddRect({ kx - 3, ay - 2 }, { kx + 3, ay + ah + 2 }, theme.rgba(255, 255, 255, 1), 2, 0, 2)
        end)
        imgui.SameLine(0, 10)
        if imgui.AlignTextToFramePadding then pcall(imgui.AlignTextToFramePadding) end
        if clear_on then
            imgui.TextDisabled(t('color.clear', { v = math.floor((1 - p.a) * 100 + 0.5) }))
        else
            imgui.TextDisabled(t('color.alpha', { v = math.floor(p.a * 100 + 0.5) }))
        end
    end
    p.moved = false
    -- ボタン
    local function color_btn(label, sid)
        local hid = W.hide_item_text(imgui)
        local hit = imgui.Button(label .. '##' .. sid)
        W.show_item_text(imgui, hid)
        W.overlay_item_text(imgui, label, 'text', 'center')
        return hit
    end
    if color_btn(t('color.done'), 'cpd_' .. id) then result = 'done' end
    imgui.SameLine()
    if color_btn(t('color.cancel'), 'cpc_' .. id) then result = 'cancel' end
    imgui.SameLine()
    if color_btn(t('color.default'), 'cpf_' .. id) then result = 'default' end
    imgui.TextDisabled(t('color.pad_hint'))
    return result
end

-- 色の行。tbl[key] は {r, g, b}（0〜255）。def は初めの色。戻り値: changed
-- opts: { section, row, label_w, tooltip_reset, alpha_key }
-- 0.1.315〜：opts.alpha_key があれば tbl[alpha_key]（0〜1、無ければ 1）が色そのものの不透明度。色えらびに不透明度の帯が出る
function W.color_row(ui, win, id, label, tbl, key, def, opts)
    opts = opts or {}
    local imgui = ui.imgui
    local cur = tbl[key]
    if type(cur) ~= 'table' then cur = { def[1], def[2], def[3] }; tbl[key] = cur end
    -- 0.1.318〜：opts.clear_key があれば tbl[clear_key]（0〜1）が透明度。中では不透明の量（1 - 透明度）として扱い、
    -- 色えらびに「透明度」の帯が出る。透明度のスライダーと同じキーなので、どちらを動かしても同じ値になる
    -- 0.1.318〜：opts.show_clear は、alpha_key（濃さ＝不透明の量）を「透明度」（1 - 濃さ）として見せる（背景の濃さなど）。
    -- clear_key／show_clear のときは透明度に自分のスライダーがあるので、色の ↺・初めの色では透明度を戻さない
    local ckey = opts.clear_key
    local akey = opts.alpha_key or ckey
    local as_clear = ckey ~= nil or (opts.show_clear == true and akey ~= nil)
    local function cur_a()
        if not akey then return 1 end
        local a = tonumber(tbl[akey])
        if a == nil then return 1 end
        if a < 0 then a = 0 elseif a > 1 then a = 1 end
        if ckey then return 1 - a end
        return a
    end
    local function set_a(na)
        na = math.floor(na * 100 + 0.5) / 100
        if ckey then tbl[ckey] = math.floor((1 - na) * 100 + 0.5) / 100 else tbl[akey] = na end
    end
    local changed = false
    local form = form_start(ui, imgui, label, opts, win .. '/' .. id, frame_h(imgui) * 2.4 + 90)
    if not form then
        local stacked = label_fits_or_wrap(ui, imgui, label, opts.wrap_w, 120)
        if not stacked then
            if opts.label_w then
                if not pcall(imgui.SameLine, opts.label_w) then imgui.SameLine() end
            else
                imgui.SameLine()
            end
        end
    end
    -- ↺（初めの色に戻す）
    local h = frame_h(imgui)
    -- 透明度（clear_key）は自分のスライダーで戻すので、色の ↺ では戻さない
    local at_default = cur[1] == def[1] and cur[2] == def[2] and cur[3] == def[3] and (as_clear or cur_a() >= 1)
    local rid = id .. '_reset'
    local rfocused, ractivated = focus.item(win, rid, opts.section, opts.row or id)
    local okp, px, py = pcall(imgui.GetCursorScreenPos)
    if okp and type(px) == 'table' then px, py = px.x or px[1], px.y or px[2] end
    local pressed = imgui.InvisibleButton('##' .. rid, { h, h })
    local hovered = imgui.IsItemHovered()
    if px and py then
        if hovered and not at_default then
            pcall(function ()
                imgui.GetWindowDrawList():AddRectFilled({ px, py }, { px + h, py + h }, theme.u32('accent', 0.18), 4)
            end)
        end
        draw_reset_icon(imgui, px, py, h, theme.u32(at_default and 'muted' or 'text', at_default and 0.35 or 0.95))
    end
    if hovered and opts.tooltip_reset then imgui.SetTooltip(opts.tooltip_reset) end
    after_item(ui, win, rid, rfocused)
    if (pressed or ractivated) and not at_default then
        tbl[key] = { def[1], def[2], def[3] }; cur = tbl[key]
        if akey and not as_clear then tbl[akey] = 1 end
        changed = true
    end
    imgui.SameLine()
    -- 見本と #RRGGBB（押すと色の窓）
    local focused, activated = focus.item(win, id, opts.section, opts.row or id)
    imgui.BeginGroup()
    window.push(ui, 'group')
    local okq, qx, qy = pcall(imgui.GetCursorScreenPos)
    if okq and type(qx) == 'table' then qx, qy = qx.x or qx[1], qx.y or qx[2] end
    local sw = math.floor(h * 1.4)
    local sw_pressed = imgui.InvisibleButton('##' .. id, { sw, h })
    imgui.SameLine(0, 8)
    if imgui.AlignTextToFramePadding then pcall(imgui.AlignTextToFramePadding) end
    local ca = cur_a()
    if ca < 1 and as_clear then
        imgui.Text(W.hex(cur) .. '  ' .. ui.t('color.clear', { v = math.floor((1 - ca) * 100 + 0.5) }))
    elseif ca < 1 then
        imgui.Text(W.hex(cur) .. string.format(' %d%%', math.floor(ca * 100 + 0.5)))
    else
        imgui.Text(W.hex(cur))
    end
    window.pop(ui, 'group')
    local clicked = sw_pressed or (imgui.IsItemClicked and imgui.IsItemClicked(0)) or false
    if tonumber(qx) and tonumber(qy) then
        pcall(function ()
            local dl = imgui.GetWindowDrawList()
            local m = math.max(2, math.floor(h * 0.15))
            if ca < 1 then checker(dl, qx, qy + m, qx + sw, qy + h - m, math.max(3, math.floor(h * 0.25))) end
            dl:AddRectFilled({ qx, qy + m }, { qx + sw, qy + h - m }, u4c(cur, ca), 4)
            dl:AddRect({ qx, qy + m }, { qx + sw, qy + h - m }, theme.rgba(255, 255, 255, 0.30), 4, 0, 1)
        end)
    end
    after_item(ui, win, id, focused)
    if form then form_ctrl_done(imgui, form) end
    local p = focus.picker(win)
    if (clicked or activated) and not (p and p.id == id) then
        local hh, ss, vv = W.rgb_to_hsv(cur)
        focus.open_picker(win, id, hh, ss, vv, { cur[1], cur[2], cur[3] })
        p = focus.picker(win)
        if p and akey then p.a = cur_a(); p.a0 = p.a; p.a_sync = p.a; p.clear = as_clear end
        hex_bufs[id] = nil
    end
    if p and p.id == id then
        local pid = '##cp_' .. id
        if not p.opened then
            pcall(imgui.OpenPopup, pid)
            p.opened = true
            local okr, x2, y2 = pcall(imgui.GetItemRectMax)
            if type(x2) == 'table' then x2, y2 = x2.x or x2[1], x2.y or x2[2] end
            if okr and tonumber(x2) and tonumber(y2) then pcall(imgui.SetNextWindowPos, { x2 + 8, y2 - h }) end
        end
        local close
        -- 0.1.318〜：開いている間に透明度のスライダー側で変わったら、帯もすぐその値に
        if akey and type(p.a) == 'number' and type(p.a_sync) == 'number' and math.abs(cur_a() - p.a_sync) > 0.001 then
            p.a = cur_a(); p.a_sync = p.a
        end
        if imgui.BeginPopup(pid) then
            window.push(ui, 'popup')
            if type(imgui.IsWindowHovered) == 'function' and imgui.IsWindowHovered() then ui.hovered_any = true end
            local r = picker_body(ui, id, p, def)
            if r == 'done' then p.done = true
            elseif r == 'cancel' then p.cancel = true
            elseif r == 'default' then
                p.h, p.s, p.v = W.rgb_to_hsv(def)
                if akey and not as_clear then p.a = 1 end
            end
            if p.done or p.cancel then
                pcall(imgui.CloseCurrentPopup)
                close = true
            end
            window.pop(ui, 'popup')
        else
            -- マウスで外を押して閉じた：そのときの色のまま
            close = true
        end
        -- 動かした色をすぐ反映（アイコンでも見える）。やめたら開く前の色
        local nc = W.hsv_to_rgb(p.h, p.s, p.v)
        if p.cancel and p.orig then nc = { p.orig[1], p.orig[2], p.orig[3] } end
        if nc[1] ~= cur[1] or nc[2] ~= cur[2] or nc[3] ~= cur[3] then
            tbl[key] = nc
            changed = true
        end
        if akey and type(p.a) == 'number' then
            local na = p.a
            if p.cancel and type(p.a0) == 'number' then na = p.a0 end
            na = math.floor(na * 100 + 0.5) / 100
            if math.abs(na - cur_a()) > 0.001 then
                set_a(na)
                changed = true
            end
            p.a_sync = cur_a()
        end
        if close then
            focus.close_picker(win)
            focus.set(win, id, false)
        end
    end
    if form then form_end(imgui, form) end
    if changed and ui.mark_settings_dirty then ui.mark_settings_dirty() end
    return changed
end

--[[
  プルダウン。choices = { { value=, label= }, ... }
  マウスは一覧から選ぶ。キー・パッドの決定では、次の値へ進める（開けない環境でも使える）。
  戻り値: changed, value
]]
function W.combo(ui, win, id, prefix, current, choices, opts)
    opts = opts or {}
    local imgui = ui.imgui
    local focused, activated = focus.item(win, id, opts.section, opts.row)
    local preview, idx = (current == nil and opts.placeholder) or tostring(current), 1
    for i, c in ipairs(choices) do
        if c.value == current then preview, idx = c.label, i end
    end
    if prefix and prefix ~= '' then
        imgui.Text(prefix)
        imgui.SameLine()
    end
    imgui.SetNextItemWidth(opts.width or 180)
    local changed, newv = false, current
    if type(imgui.BeginCombo) == 'function' then
        local opened = imgui.BeginCombo('##' .. id, preview)
        if opened then
            window.push(ui, 'combo')
            for _, c in ipairs(choices) do
                local sel = (c.value == current)
                local sl = (c.label or '') .. '##c_' .. tostring(c.value)
                local hid = W.hide_item_text(imgui)
                local hit = imgui.Selectable(sl, sel)
                W.show_item_text(imgui, hid)
                W.overlay_item_text(imgui, c.label or '', 'text', 'left')
                if hit then
                    changed, newv = true, c.value
                end
                if sel then pcall(imgui.SetItemDefaultFocus) end
            end
            window.pop(ui, 'combo')
        end
    else
        local bl = preview .. ' ▾'
        local hid = W.hide_item_text(imgui)
        local hit = imgui.Button(bl .. '##' .. id, { opts.width or 0, 0 })
        W.show_item_text(imgui, hid)
        W.overlay_item_text(imgui, bl, 'text', 'center')
        if hit then
            local nidx = idx + 1
            if nidx > #choices then nidx = 1 end
            changed, newv = true, choices[nidx].value
        end
    end
    after_item(ui, win, id, focused)
    -- キー・パッド：決定で一覧を開く（上下で動かし、決定で選ぶ、キャンセルで一覧だけ閉じる）
    local can_popup = type(imgui.OpenPopup) == 'function' and type(imgui.BeginPopup) == 'function'
        and type(imgui.EndPopup) == 'function' and type(imgui.Selectable) == 'function'
    local dd = focus.dropdown(win)
    if activated and not changed and #choices > 0 then
        if can_popup then
            focus.open_dropdown(win, id, idx, #choices)
            dd = focus.dropdown(win)
        else
            local nidx = idx + 1
            if nidx > #choices then nidx = 1 end
            changed, newv = true, choices[nidx].value
        end
    end
    if dd and dd.id == id and can_popup then
        local pid = '##dd_' .. id
        local okr, x1, y1 = pcall(imgui.GetItemRectMin)
        local okr2, x2, y2 = pcall(imgui.GetItemRectMax)
        if type(x1) == 'table' then x1, y1 = x1.x or x1[1], x1.y or x1[2] end
        if type(x2) == 'table' then x2, y2 = x2.x or x2[1], x2.y or x2[2] end
        if not dd.opened then
            pcall(imgui.OpenPopup, pid)
            dd.opened = true
        end
        if okr and okr2 and x1 and y2 then
            pcall(imgui.SetNextWindowPos, { x1, y2 + 2 })
        end
        if imgui.BeginPopup(pid) then
            window.push(ui, 'popup')
            -- 一覧の上をマウスで押しても「窓の外」にしない
            if type(imgui.IsWindowHovered) == 'function' and imgui.IsWindowHovered() then ui.hovered_any = true end
            for i, c in ipairs(choices) do
                local here = (i == dd.idx)
                local shown = (here and '▶ ' or '   ') .. (c.label or '')
                local sl = shown .. '##dd_' .. id .. '_' .. tostring(c.value)
                local hid = W.hide_item_text(imgui)
                local hit = imgui.Selectable(sl, here)
                W.show_item_text(imgui, hid)
                W.overlay_item_text(imgui, shown, 'text', 'left')
                if hit then
                    dd.idx = i; dd.pick = true
                end
                if here then pcall(imgui.SetScrollHereY, 0.5) end
            end
            if dd.pick then
                local c = choices[dd.idx]
                if c then changed, newv = (c.value ~= current), c.value end
                pcall(imgui.CloseCurrentPopup)
                focus.close_dropdown(win)
            end
            window.pop(ui, 'popup')
        else
            -- マウスで外を押して閉じたなど
            focus.close_dropdown(win)
        end
    end
    return changed, newv
end


-- テスト・設定の2列フォーム用
W._form_start = form_start
W._form_end = form_end
W._form_ctrl_done = form_ctrl_done

return W
