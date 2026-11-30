local Progress={}
LivingWorld.CrewProgress=Progress

local assignments,owners,watermark,totals={},{},{},{}

function Progress.reset()
    assignments,owners,watermark,totals={},{},{},{}
end

function Progress.assignment(player)
    return assignments[player]
end

function Progress.owner(lot)
    return owners[lot]
end

function Progress.total(player)
    return totals[player] or 0
end

function Progress.observe(lot,cleared)
    local count=math.max(0,math.floor(cleared))
    local prior=watermark[lot] or 0
    local owner=owners[lot]
    if owner and count>prior then totals[owner]=Progress.total(owner)+count-prior end
    watermark[lot]=math.max(prior,count)
end

function Progress.release(player)
    local lot=assignments[player]
    if lot then owners[lot]=nil; assignments[player]=nil end
end

function Progress.claim(player,lot,cleared)
    if owners[lot]==player then return true end
    if owners[lot] then return false end
    Progress.release(player)
    Progress.observe(lot,cleared)
    assignments[player],owners[lot]=lot,player
    return true
end

function Progress.depart(player)
    Progress.release(player)
    totals[player]=nil
end
