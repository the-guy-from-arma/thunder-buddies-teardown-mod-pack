CrewComms={}
local CrewComms=CrewComms
local standalone='mods.available.steam-3812301496.active'
local legacy='mods.available.steam-3620875552.active'
local roster={}
local chatStarted,crewMenuOpen=false,false
local arrivals={}
local noticeLifetime=6

function CrewComms.available()
    return shared.crewCommsBundled==true or GetBool(standalone)
end

function CrewComms.initServer()
    shared.crewCommsBundled=not (GetBool(standalone) or GetBool(legacy))
    roster={}
    for _,player in ipairs(GetAllPlayers()) do roster[player]=true end
    if shared.crewCommsBundled then PC.serverInit() end
end

function CrewComms.serverTick(dt,players)
    if shared.crewCommsBundled then PC.serverTick(dt) end
    local current={}
    for _,player in ipairs(players) do
        current[player]=true
        if not roster[player] then
            local name=GetPlayerName(player)
            if name=='' then name='Player '..player end
            for _,viewer in ipairs(players) do
                if viewer~=player then ClientCall(viewer,'client.crewJoined',name) end
            end
        end
    end
    roster=current
end

function client.crewJoined(name)
    arrivals[#arrivals+1]={name=name:gsub('%c',' '),expires=GetTime()+noticeLifetime}
    if #arrivals>3 then table.remove(arrivals,1) end
end

function CrewComms.initClient()
    chatStarted,crewMenuOpen=false,false
    arrivals={}
end

PC.cfg.winW,PC.cfg.winH=820,236
PC.cfg.feedLines=4
PC.cfg.sndDir='MOD/proximity/snd/'
PC.cfg.bubbleFont='MOD/proximity/fonts/pangolin.ttf'
PC.KO_FONT={regular='MOD/proximity/fonts/notosanskr-regular.ttf',bold='MOD/proximity/fonts/notosanskr-bold.ttf'}

local dockKey=PC.cfg.save..'crewdock'
function PC.setDock(index)
    local state=PC.C()
    state.dock=((index-1)%#PC.DOCKS)+1
    SetString(dockKey,PC.DOCKS[state.dock][1])
end

PC.hooks.inLobby=function() return GetBool('proxchat.lobby') end
PC.hooks.blockKeys=function() return crewMenuOpen or GetBool('proxchat.block') end

local drawChatHint=PC.drawHint
function PC.drawHint(layout)
    if not crewMenuOpen then drawChatHint(layout) end
end

function CrewComms.clientTick(dt,menuOpen)
    crewMenuOpen=menuOpen
    if not shared.crewCommsBundled then return end
    if not chatStarted then
        PC.clientInit()
        local saved=GetString(dockKey)
        PC.C().dock=PC.dockIndex(saved~='' and saved or 'tl')
        chatStarted=true
    end
    PC.clientTick(dt)
    PC.apiCheckTick()
end

function CrewComms.postUpdate()
    if chatStarted and shared.crewCommsBundled then PC.bobApply() end
end

-- Render the received history from this client so the feed follows the original range and mute rules.
function PC.drawFeed(layout)
    local now=GetTime()
    local size=PC.textPx(23)
    local width=layout.W-36
    local lines={}
    local height=0
    local function take(entries)
        for index=#entries,1,-1 do
            if #lines>=PC.cfg.feedLines then break end
            local entry=entries[index]
            local left=PC.cfg.life-(now-entry.t)
            if left>0 then
                local lineHeight=PC.drawLine(entry,width,size,1,true)
                if height+lineHeight+9>layout.H-24 then break end
                height=height+lineHeight+9
                lines[#lines+1]={entry=entry,height=lineHeight,alpha=math.min(1,left/1.5)}
            end
        end
    end
    UiPush()
    UiAlign('left top')
    take(PC.liveLines())
    take(PC.history())
    if #lines>0 then
        local y=layout.dock:find('b',1,true) and layout.y+layout.H-height-15 or layout.y
        local alpha=0
        for _,line in ipairs(lines) do alpha=math.max(alpha,line.alpha) end
        UiTranslate(layout.x,y)
        UiColor(.055,.078,.096,.91*alpha)
        UiRoundedRect(layout.W,height+15,5)
        UiColor(.39,.72,.95,.93*alpha)
        UiRect(3,height+15)
        UiTranslate(17,11)
        for index=#lines,1,-1 do
            local row=lines[index]
            PC.drawLine(row.entry,width,size,row.alpha)
            UiTranslate(0,row.height+9)
        end
    end
    UiPop()
end

local function drawArrivals()
    local now=GetTime()
    while #arrivals>0 and arrivals[1].expires<=now do table.remove(arrivals,1) end
    if #arrivals==0 then return end
    UiPush()
    UiAlign('left top')
    UiTranslate(math.max(20,UiWidth()-344),112)
    if UiTextDisableWildcards then UiTextDisableWildcards(true) end
    for _,arrival in ipairs(arrivals) do
        local alpha=math.min(1,arrival.expires-now)
        UiColor(.055,.078,.096,.95*alpha)
        UiRoundedRect(320,49,5)
        UiColor(.46,.86,.69,alpha)
        UiRect(3,49)
        UiPush()
        UiTranslate(15,8)
        UiWordWrap(288)
        UiFont('regular.ttf',13)
        UiText('PLAYER JOINED')
        UiTranslate(0,17)
        UiColor(.94,.96,.98,alpha)
        UiFont('bold.ttf',16)
        UiClipRect(288,19)
        UiText(arrival.name)
        UiPop()
        UiTranslate(0,56)
    end
    UiPop()
end

function CrewComms.draw()
    if chatStarted and shared.crewCommsBundled then PC.draw() end
    drawArrivals()
end
