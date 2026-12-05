-- 0.1.340：本のカードをダブルクリックして詳細だけの窓を開き、戻ったとき、前と同じ絞り込み・見出し・縦位置・たたみで出す
require('fake_env')
dofile(ROOT .. '/astertrail.lua')
FAKE.events.load()
local app = require('src.app')
eq(app.VERSION, '1.1.357', 'version')
local book = require('src.ui.book')
local theme = require('src.ui.theme')
local json = require('src.lib.json')
FAKE.player = { name = 'Back340', zone = 230, tidx = 5, status = 0 }
frames(1)
local S = app._settings()
local Q = 'quest.sandoria.001'

local function setup()
    app.open_window('book')
    S.book.tab = 'quest'
    S.book.filters.show.completed = false
    S.book.filters.text = ''
    book.set_heading(S, 'quest', book.ALL_ID)
    S.book.scroll.quest = 345
    S.book.tree_scroll.quest = 12
    S.book.collapsed.quest = { ['some.heading'] = true }
    S.book.sf_filters_open = true
    frame(); frame()
end
local function before()
    return json.encode({ S.book.tab, S.book.filters, book.current_heading(S, 'quest'), S.book.collapsed })
end

for _, look in ipairs({ 'classic', 'sf' }) do
    S.look = look; theme.set_look(look)
    for _, how in ipairs({ 'close', 'to_book' }) do
        setup()
        local want = before()
        local want_scroll = S.book.scroll.quest
        app.open_detail_solo(Q)
        check(app.state.open.detail and not app.state.open.book, look .. '/' .. how .. ': detail open, book closed')
        check(app.state.book_snapshot ~= nil, 'snapshot kept')
        -- 詳細を見ているあいだに、本の見出しが変わっても（ほかの所が触っても）戻す
        book.set_heading(S, 'quest', 'changed.heading')
        S.book.scroll.quest = want_scroll + 99
        frame()
        if how == 'close' then app.close_window('detail') else app.select_in_book(Q) end
        check(app.state.open.book and not app.state.open.detail, look .. '/' .. how .. ': back in the book')
        eq(before(), want, look .. '/' .. how .. ': same filters, heading, tab, collapsed')
        eq(S.book.scroll.quest, want_scroll, look .. '/' .. how .. ': same scroll')
        eq(S.book.last_row, Q, look .. '/' .. how .. ': the quest stays selected')
        eq(app.state.book_jump_row, nil, look .. '/' .. how .. ': no jump to the heading')
        eq(S.book.sf_filters_open, true, look .. '/' .. how .. ': filter panel as before')
        eq(app.state.book_snapshot, nil, 'snapshot used once')
        frame()
        eq(book.current_heading(S, 'quest'), book.ALL_ID, look .. '/' .. how .. ': heading still all after a frame')
    end
end

-- トラッカーから開いたときは今までどおり（本を開かない・覚えない）
app.close_window('book')
app.open_detail_solo(Q, 'tracker')
eq(app.state.book_snapshot, nil, 'tracker: no snapshot')
app.close_window('detail')
check(not app.state.open.book, 'tracker: book stays closed')
-- 本の外から「本へ」：今までどおりその項目へ飛ぶ
app.open_detail_solo(Q, 'compass')
app.select_in_book(Q)
check(app.state.open.book, 'compass: to book opens the book')
