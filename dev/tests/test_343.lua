-- 0.1.343：CatsEyeXI 日本語Wiki との照合（T-22）。食いちがいは注に残す（推測で直さない）
require('fake_env')
local app = require('src.app')
eq(app.VERSION, '1.1.357', 'version')
dofile(ROOT .. '/astertrail.lua')
FAKE.events.load()
FAKE.player = { name = 'T343', zone = 230, tidx = 5, status = 0 }
frames(1)
local D = app._data()
local function find(name)
    for id = 1, 400 do
        local q = D:quest(string.format('quest.catseye.%03d', id))
        if q and q.name_en == name then return q end
    end
end
local function first_step(q)
    local s = q and q.steps and q.steps[1]
    if type(s) == 'string' then s = D:step(s) end
    return s
end
local c = first_step(find('Chasing the Light'))
check(c and c.text_ja and c.text_ja:find('(M-6)', 1, true) and c.text_ja:find('(M-8)', 1, true), 'Chasing the Light: M-6/M-8 conflict noted')
check(c and c.location and c.location.grid == 'M-8', 'Chasing the Light: step stays M-8')
local b = first_step(find('Blast to the Past'))
check(b and b.text_ja and b.text_ja:find('(G-5)', 1, true), 'Blast to the Past: G-5 conflict noted')
check(b and b.location and b.location.grid == 'H-5', 'Blast to the Past: step stays H-5')
print('test_343 ok')
