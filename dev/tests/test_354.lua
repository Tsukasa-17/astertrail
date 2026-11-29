-- 0.1.354（t1106u）：頭上の名前の横に印が出ない件。
-- ライブで見た原因：Navigating the Nest（quest.catseye.088）は完了済みで、デバッグ（状態ボタン）が ON。
-- 完了したクエストの「今」の手順の相手は wanted に入るが icon が nil で、頭上は no_icon（クエスト名だけ）になっていた。
-- 直し：デバッグで出す完了クエストの相手には 'complete' の印。CatsEye 独自なら モードの絵＋完了の札（ce_ace_complete）。
require('harness')
local data_mod = require('src.core.data')
local progress = require('src.core.progress')
local marks = require('src.core.marks')
local mu = require('src.ui.marks')

local D = data_mod.load(posix_fs(), ROOT .. '/data/')
eq(#D.errors, 0, 'data errors')
local P = progress.new({ data = D, max_pins = function () return 10 end, on_change = function () end })
P:reset({ server = 'catseye', name = 'Test' })

local QID = 'quest.catseye.088'
local q = D:quest(QID)
check(q ~= nil and q.category == 'catseye', 'Navigating the Nest is a CatsEye quest')
P:set_state(QID, 'completed')
-- ライブと同じ：完了済みで、今の手順は r01（デバッグで選んだ手順）
P:set_current_step(QID, QID .. '#r01')
eq(marks.quest_icon(D, P, q, {}), nil, 'completed, not repeatable: quest_icon is nil (unchanged)')

local function bella(opts)
    local out = {}
    for _, w in ipairs(marks.in_zone(marks.wanted(D, P, opts), 197)) do
        if w.quest_id == QID and w.target_id == 'npc.197.Bella' then out[#out + 1] = w end
    end
    return out
end
-- デバッグ OFF：完了したクエストは出ない（今までどおり）
eq(#bella({ fame = false }), 0, 'debug off: completed quest not wanted')
-- デバッグ ON：Bella に完了の印（前は icon = nil）
local ws = bella({ fame = false, debug = true })
check(#ws >= 1, 'debug on: Bella wanted')
local w = ws[1]
eq(w.icon, 'complete', 'debug completed -> complete icon')
check(w.catseye == true, 'catseye flag')
local ui = { catseye_look = function () return 'ce_ace' end }
eq(mu.w_look(ui, w), 'ce_ace_complete', 'overhead look = ACE gem + complete badge')

-- ふつうのクエストもデバッグの完了は 'complete'（印が消えていない）
local RQ
for _, rq in ipairs(D.quests) do
    if rq.category ~= 'catseye' and rq.kind ~= 'mission' and rq.repeatable ~= 'yes' and rq.steps and rq.steps[1] and rq.steps[1].target then
        RQ = rq; break
    end
end
check(RQ ~= nil, 'found a regular quest')
P:set_state(RQ.id, 'completed')
P:set_current_step(RQ.id, RQ.steps[1].id)
local found
for _, e in ipairs(marks.wanted(D, P, { fame = false, debug = true })) do
    if e.quest_id == RQ.id and e.role ~= 'hunt' then found = e; break end
end
check(found ~= nil, 'regular completed quest wanted in debug')
eq(found.icon, 'complete', 'regular debug completed -> complete')
eq(mu.w_look(ui, found), 'complete', 'regular look unchanged (no gem)')
-- 受注中・未受注の印は変わらない
local sub
for _, e in ipairs(marks.wanted(D, P, { fame = false })) do
    if e.catseye and e.quest_id ~= QID then sub = e; break end
end
check(sub ~= nil and sub.icon ~= nil, 'other CatsEye quests keep their icon')

-- 頭上の箱：look = ce_ace_complete なら印の箱（画像）を作り、ce_ace_complete.png を使う
local ext = require('src.platform.vanacore_ext')
local made, attached = {}, {}
local old = _G.vana
_G.vana = {
    ui = {
        image = function (o) local b = { file = o.file, width = o.width, height = o.height }; made[#made + 1] = b; return b end,
        text = function (o) return { text = o.text, width = 100, height = 20 } end,
    },
    world = {
        attach = function (box, index, opts) attached[#attached + 1] = { box = box, index = index }; return true end,
        detach = function () return true end,
        update = function () return true end,
    },
}
ext.clear_name_marks()
check(ext.set_name_marks({ { index = 1801, role = 'talk', look = mu.w_look(ui, w), icon = 36, label = 'Navigating the Nest', layer = 0 } }), 'set_name_marks ok')
eq(ext.attach_kind(), 'image', 'mark slot is an image')
check(#made >= 1 and tostring(made[1].file):find('ce_ace_complete%.png$') ~= nil, 'image file is ce_ace_complete.png: ' .. tostring(made[1] and made[1].file))
local mark_att = false
for _, a in ipairs(attached) do if a.box == made[1] and a.index == 1801 then mark_att = true end end
check(mark_att, 'mark attached to Bella')
-- 前（no_icon）だと印の箱は無い
ext.clear_name_marks(); made = {}
ext.set_name_marks({ { index = 1801, role = 'talk', no_icon = true, icon = 36, label = 'Navigating the Nest', layer = 0 } })
eq(#made, 0, 'no_icon -> no image box (the 0.1.353 symptom)')
ext.clear_name_marks()
_G.vana = old
