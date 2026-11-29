LivingWorld = {}

local World = {}
World.__index = World

local careers = {}

function LivingWorld.registerCareer(id, definition)
    assert(not careers[id], "Career already registered: " .. id)
    careers[id] = definition
end

function LivingWorld.newWorld(state)
    return setmetatable({state=state, listeners={}, elapsed=0, changed=false}, World)
end

function World:on(event, listener)
    local listeners = self.listeners[event] or {}
    listeners[#listeners+1] = listener
    self.listeners[event] = listeners
end

function World:emit(event, record)
    for _,listener in ipairs(self.listeners[event] or {}) do listener(record) end
end

function World:advance(seconds)
    self.elapsed = self.elapsed + seconds
    local minutes = math.floor(self.elapsed)
    if minutes == 0 then return end
    self.elapsed = self.elapsed - minutes
    self.state.minute = self.state.minute + minutes
    self.changed = true
    self:emit("time.advanced", self.state.minute)
end

function World:clock()
    local minute = self.state.minute % 1440
    return math.floor(self.state.minute / 1440) + 1, string.format("%02d:%02d", math.floor(minute / 60), minute % 60)
end

function World:career()
    return careers[self.state.career]
end

function World:recordPayment(amount, category)
    local nextBalance = self.state.balance + amount
    if nextBalance < 0 then return false end
    self.state.balance = nextBalance
    if amount >= 0 then self.state.earned = self.state.earned + amount
    else self.state.spent = self.state.spent - amount end
    self.changed = true
    self:emit("economy.payment", {amount=amount, category=category, balance=nextBalance})
    return true
end

function World:acceptContract()
    local career = self:career()
    if not career or self.state.job == "active" then return false end
    self.state.job = "active"
    self.changed = true
    self:emit("contract.accepted", career.contract)
    return true
end

function World:observeContract(remaining, protectedLoss)
    if self.state.job ~= "active" then return end
    local contract = self:career().contract
    if protectedLoss > contract.protectedTolerance then
        self.state.job = "failed"
        self.state.failed = self.state.failed + 1
        self.state.reputation = math.max(0, self.state.reputation - 5)
        self.changed = true
        self:emit("contract.failed", contract)
        return "failed"
    end
    if remaining > contract.targetRemaining then return end
    self.state.job = "completed"
    self.state.completed = self.state.completed + 1
    self.state.reputation = math.min(100, self.state.reputation + 8)
    self:recordPayment(contract.payment, "demolition")
    self:emit("contract.completed", contract)
    return "completed"
end
