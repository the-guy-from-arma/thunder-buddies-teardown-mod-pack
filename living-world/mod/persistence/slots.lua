local Save = {version=8, slots=3, prefix="savegame.mod.thunderbuddieslivingworld."}
LivingWorld.Save = Save

local jobId = {available=0, active=1, completed=2, failed=3}
local jobs = {[0]="available", "active", "completed", "failed"}

local function checksum(payload)
    local value = 7
    for i=1,#payload do value = (value * 131 + payload:byte(i)) % 2147483647 end
    return value
end

function Save.new(name)
    if type(name) ~= "string" then return end
    name = name:match("^%s*(.-)%s*$")
    if #name == 0 or #name > 24 or name:find("[^A-Za-z0-9 .'-]") then return end
    return {name=name, career="construction", minute=420, balance=500, earned=0, spent=0,
        completed=0, failed=0, reputation=45, job="available", properties=0, robberies=0, met=0, rates={}, buildings={}}
end

local function encode(state, generation)
    local rates={}
    for index=1,9 do rates[index]=state.rates[index] or 0 end
    local work={}
    for id,order in pairs(state.buildings or {}) do
        local fields={id,order.scope,order.stage,order.fee}
        if order.desk then
            fields[5]=math.floor(order.desk[1]*10+.5)
            fields[6]=math.floor(order.desk[3]*10+.5)
        end
        work[#work+1]=table.concat(fields,",")
    end
    table.sort(work)
    local payload = table.concat({Save.version,generation,state.name,state.career,state.minute,state.balance,
        state.completed,state.failed,state.reputation,jobId[state.job],state.earned,state.spent,
        state.properties,state.robberies,state.met,table.concat(rates,","),table.concat(work,";")}, "|")
    return checksum(payload) .. ":" .. payload
end

local function decode(raw)
    if type(raw) ~= "string" or #raw > 8192 then return end
    local digest,payload = raw:match("^(%d+):(.+)$")
    if not digest or tonumber(digest) ~= checksum(payload) then return end
    local parts = {}
    for field in (payload .. "|"):gmatch("([^|]*)|") do parts[#parts+1] = field end
    local version = tonumber(parts[1])
    local lengths={10,12,14,16,17,17,17,17}
    if #parts~=lengths[version] then return end
    local state = Save.new(parts[3])
    if not state or parts[4] ~= "construction" then return end
    local numbers = {}
    for _,index in ipairs({2,5,6,7,8,9,10,11,12,13,14,15}) do
        local field = parts[index] or "0"
        if not field:match("^%d+$") or tonumber(field) > 2000000000 then return end
        numbers[index] = tonumber(field)
    end
    if numbers[2]<1 or numbers[9]>100 or not jobs[numbers[10]] or numbers[13]>19682 or numbers[14]>511 or numbers[15]>262143 then return end
    state.minute,state.balance,state.completed,state.failed = numbers[5],numbers[6],numbers[7],numbers[8]
    state.reputation,state.job,state.earned,state.spent = numbers[9],jobs[numbers[10]],numbers[11],numbers[12]
    state.properties,state.robberies=numbers[13],numbers[14]
    state.met=numbers[15]
    if version>=4 then
        local index=0
        for field in (parts[16]..","):gmatch("([^,]*),") do
            index=index+1
            if not field:match("^%d+$") or tonumber(field)>100000 then return end
            state.rates[index]=tonumber(field)
        end
        if index~=9 then return end
    end
    if version>=5 and parts[17]~="" then
        local count=0
        for entry in (parts[17]..";"):gmatch("([^;]*);") do
            local id,scope,stage,fee,position=entry:match("^([abdfhikmopsuvy][0-9a-f]+),([12]),([123]),(%d+)(.*)$")
            fee=tonumber(fee)
            count=count+1
            if not id or #id~=11 or state.buildings[id] or not fee or fee<1 or fee>99999 or count>128 then return end
            local map=id:sub(1,1)
            if (version<7 and map=="o") or (version<8 and map=="s") then return end
            local desk
            if position~="" then
                local x,z=position:match("^,(-?%d+),(-?%d+)$")
                x,z=tonumber(x),tonumber(z)
                if version<6 or not x or not z or math.abs(x)>1000000 or math.abs(z)>1000000 then return end
                desk={x/10,0,z/10}
            end
            state.buildings[id]={scope=tonumber(scope),stage=tonumber(stage),fee=fee,desk=desk}
        end
    end
    return state,numbers[2],version
end

local function readBank(store, slot, bank)
    local raw = store.read(Save.prefix .. slot .. "." .. bank)
    local state,generation,version = decode(raw)
    return {state=state,generation=generation or 0,version=version,present=raw~=nil and raw~=""}
end

function Save.inspect(store, slot)
    if type(slot) ~= "number" or slot%1 ~= 0 or slot < 1 or slot > Save.slots then return end
    local a,b = readBank(store,slot,"a"),readBank(store,slot,"b")
    local bank,backup = a,b
    if b.generation > a.generation then bank,backup = b,a end
    if not bank.state then return nil, (a.present or b.present) and "corrupt" or "empty", a,b end
    local reason = backup.present and not backup.state and "recovered" or "ready"
    if bank.version ~= Save.version and reason == "ready" then reason="migrated" end
    return bank.state,reason,a,b
end

function Save.write(store, slot, state)
    local _,_,a,b = Save.inspect(store,slot)
    if not a then return false end
    local generation = math.max(a.generation,b.generation) + 1
    -- Write the older bank first, keeping the latest valid snapshot available if an update is interrupted.
    local key = Save.prefix .. slot .. "." .. (a.generation <= b.generation and "a" or "b")
    local value = encode(state,generation)
    if not decode(value) then return false end
    store.write(key,value)
    return store.read(key) == value
end
