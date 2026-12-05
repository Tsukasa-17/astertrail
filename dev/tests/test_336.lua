-- 0.1.336：CatsEye のオーグメントを日本語に（公式の日本語名のファイル・FF11用語辞典の書き方。確かめられない言葉は英語のまま）
require('fake_env')
local app = require('src.app')
eq(app.VERSION, '1.1.357', 'version')
local data_mod = require('src.core.data')
local json = require('src.lib.json')
local item_tip = require('src.ui.item_tip')
local D = data_mod.load(posix_fs(), ROOT .. '/data/')

local f = io.open(ROOT .. '/dev/catseye/augment_ja.json', 'r'); local AJ = json.decode(f:read('*a')); f:close()
eq(AJ.terms['Subtle Blow'].ja, 'モクシャ', 'Subtle Blow'); eq(AJ.terms['Accuracy'].ja, '命中', 'Accuracy')
eq(AJ.terms['Zanshin'].ja, '残心', 'Zanshin'); eq(AJ.terms['Ranged Attack'].ja, '飛攻', 'Ranged Attack')
for k, v in pairs(AJ.terms) do check(type(v.ja) == 'string' and v.ja ~= '', 'term confirmed: ' .. k) end

local by = {}
local function walk(o)
    if type(o) ~= 'table' then return end
    if o.augment and o.name_en then by[o.name_en] = o end
    for _, v in pairs(o) do walk(v) end
end
walk(D.quests or {}); walk(D.quest_by_id or {})
local function aug(n) return by[n] and by[n].augment end
eq(aug('Soil Hachimaki'), 'モクシャ+3 VIT+2', 'Soil Hachimaki')
eq(aug('Soil Gi'), '残心+2% DEX+2', 'Soil Gi')
eq(aug('Soil Tekko'), '格闘スキル+1 片手刀スキル+1 両手刀スキル+1', 'Soil Tekko')
eq(aug('Soil Sitabaki'), 'カウンター+2 AGI+2', 'Soil Sitabaki')
eq(aug('Soil Kyahan'), 'モクシャ+3 STR+2', 'Soil Kyahan')
eq(aug('Silver Obi'), 'MP+10 詠唱中断率ダウン8% ペット:攻+1 飛攻+1', 'Silver Obi')
eq(aug("Seer's Slacks"), '魔命+2 ペット:命中+2 ペット:飛命+2', 'Seer\'s Slacks')
eq(aug('Noct Beret'), 'クリティカルヒット+2% 回避+2', 'Noct Beret')
eq(aug('Tundra Mantle'), 'MND+2 CHR+2 コンサーブMP+2', 'Tundra Mantle')
eq(aug('Holy Breastplate'), 'MND+3 命中+5 攻+5', 'Holy Breastplate')
-- 確かめられない言葉は英語のまま
eq(aug('Crossbow'), 'DMG/Resist "Death": +3 AGI+3', 'Death resist stays English')
eq(by['Crossbow'].augment_en, nil, 'no translation recorded')
-- 英語の元は残す
eq(by['Soil Hachimaki'].augment_en, 'Subtle Blow+3, VIT+2', 'english kept')
-- 吹き出しにそのまま出る
local got
for _, ln in ipairs(item_tip.lines(nil, { kind = 'item', name = '大地の鉢巻', augment = aug('Soil Hachimaki') })) do
    if ln.augment then got = ln.text end
end
eq(got, 'モクシャ+3 VIT+2', 'tooltip shows ja')
-- 英語の言葉が残っているのは「Death」の 3 つだけ
local left = 0
for name, o in pairs(by) do
    local s = o.augment:gsub('[A-Z][A-Z][A-Z]?[+-]%d+', ''):gsub('[HM]P[+-]%d+', '')
    if s:find('%a%a') then left = left + 1 end
end
eq(left, 3, 'only the Death-resist ones keep English words')
