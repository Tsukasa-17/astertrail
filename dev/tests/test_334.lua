-- 0.1.334：アイテムのツールチップ（品の吹き出し）の文字サイズを設定で変えられる（t1041u/t1042u）
require('fake_env')
local smod = require('src.core.settings')
local json = require('src.lib.json')

-- 保存と初期値：初期 100%、範囲 70〜400%（4K 用）。まだ無い保存は「その他」の値
do
    eq(smod.defaults().fonts.item_tip, 1.0, 'default 100%')
    local lo, hi = smod.font_range('item_tip')
    eq(lo, 0.7, 'min 70%'); eq(hi, 4.0, 'max 400% (4K)')
    eq(smod.merge({}).fonts.item_tip, 1.0, 'empty save: 100%')
    eq(smod.merge({ font_scale = 1.5, fonts = { book = 1.0 } }).fonts.item_tip, 1.5, 'old save: follows その他')
    eq(smod.merge({ fonts = { item_tip = 9 } }).fonts.item_tip, 4.0, 'clamped')
    local m = smod.merge({ fonts = { item_tip = 2.2 } })
    eq(smod.merge(json.decode(json.encode(m))).fonts.item_tip, 2.2, 'round trip')
    eq(smod.font_for(m, 'item_tip'), 2.2, 'font_for')
end

-- 言葉（日本語・英語）
for _, lang in ipairs({ 'ja', 'en' }) do
    local f = io.open(ROOT .. '/locales/' .. lang .. '.json', 'r'); local L = json.decode(f:read('*a')); f:close()
    check(type(L['settings.font_item_tip']) == 'string' and L['settings.font_item_tip'] ~= '', lang .. ' classic label')
    check(type(L['sf.set.font_item_tip']) == 'string' and L['sf.set.font_item_tip'] ~= '', lang .. ' sf label')
end

dofile(ROOT .. '/astertrail.lua')
FAKE.events.load()
local app = require('src.app')
eq(app.VERSION, '1.1.357', 'version')
FAKE.player = { name = 'T334', zone = 230, tidx = 5, status = 0 }
frames(1)
local S = app._settings()
local theme = require('src.ui.theme')
local item_tip = require('src.ui.item_tip')
local sui = require('src.ui.settings_ui')

-- 設定の「文字サイズ」：クラシックと SF の両方に出る（「その他」の手前）
S.look = 'classic'; theme.set_look('classic')
app.close_all(); app.open_window('settings'); frame()
sui.select_tab('look'); frame(); frame()
check(labeled('##font_item_tip') or texted('文字サイズ（アイテムのツールチップ）'), 'classic: item tooltip font')
app.close_window('settings'); frame()
S.look = 'sf'; theme.set_look('sf')
app.close_all(); app.open_window('settings'); frame(); frame()
sui.select_tab('look'); frame(); frame(); frame()
check(labeled('##font_item_tip') or texted('アイテムのツールチップの文字サイズ'), 'sf: item tooltip font')
app.close_window('settings'); frame()

-- 描画：くっきりフォントが無いときは窓の倍率。見出しは 1.18 倍。アイコンの枠も同じ倍率
local scales = {}
local fake = setmetatable({
    BeginTooltip = function () return true end,
    SetWindowFontScale = function (s) scales[#scales + 1] = s end,
    GetFontSize = function () return 16 end,
}, { __index = function () return function () end end })
local ui = { imgui = fake, settings = { fonts = { item_tip = 2.0 }, font_crisp = false }, _font_base = 16 }
eq(item_tip.font_scale(ui), 2.0, 'scale from settings')
eq(item_tip.font_scale({ settings = { fonts = { item_tip = 99 } } }), 4.0, 'scale clamped')
eq(item_tip.font_scale(nil), 1.0, 'no settings: 100%')
local pushed, ws = item_tip.apply_font(ui, 2.0)
check(not pushed, 'no crisp font')
eq(ws, 2.0, 'window scale 2.0')
-- 親の窓で大きいフォントを積んでいる（文字 24px）ときは割り戻す
local fake2 = setmetatable({ SetWindowFontScale = function () end, GetFontSize = function () return 24 end },
    { __index = function () return function () end end })
local _, ws2 = item_tip.apply_font({ imgui = fake2, settings = { font_crisp = false }, _font_base = 16 }, 1.5)
check(math.abs(ws2 - 1.0) < 1e-6, 'inherited 1.5x font: scale back to 1.5 total (ws 1.0)')
local icon1, box1 = item_tip.icon_sizes(1.0)
local icon2, box2 = item_tip.icon_sizes(2.0)
eq(icon1, 48, 'icon 48 at 100%'); eq(icon2, 96, 'icon 96 at 200%'); eq(box2, 108, 'box 108 at 200%')
scales = {}
item_tip.draw(ui, { kind = 'item', id = 12458, name = '大地の鉢巻', augment = 'Subtle Blow+3, VIT+2' })
local saw_head
for _, s in ipairs(scales) do if math.abs(s - 2.0 * 1.18) < 1e-6 then saw_head = true end end
check(saw_head, 'heading at 1.18x of the tooltip size')
eq(scales[#scales], 2.0, 'back to the tooltip size after the heading')

-- くっきりフォントがあるときはその大きさで積んで、最後に外す
local cf = require('src.ui.crisp_font')
local o_active, o_push, o_pop = cf.active, cf.push, cf.pop
local got_px, popped = nil, 0
cf.active = function () return true end
cf.push = function (_, _, base, scale) got_px = base * scale; return true end
cf.pop = function () popped = popped + 1 end
item_tip.draw({ imgui = fake, settings = { fonts = { item_tip = 1.5 } }, _font_base = 16 }, { kind = 'item', id = 12458, name = '大地の鉢巻' })
cf.active, cf.push, cf.pop = o_active, o_push, o_pop
eq(got_px, 24, 'crisp font 16px x 150%')
eq(popped, 1, 'crisp font popped once')
