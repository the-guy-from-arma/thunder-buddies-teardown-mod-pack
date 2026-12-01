-- These Workshop editions use main.xml for their options scene and load a
-- separate level when the host starts the worksite.
local worksiteMenus={
    ["3681291029"]=true, -- Oak Street MP
    ["3309314451"]=true, -- Oak Street SP
    ["2498343049"]=true, -- Acacia Apartments
    ["3380825756"]=true, -- Moonrise District
    ["3520589716"]=true, -- Grandma's House and Property One
    ["3147816419"]=true, -- The Soviet Yard SP
    ["3003605335"]=true, -- Downtown
    ["2430961153"]=true, -- Voxel Plaza
    ["3047993521"]=true, -- Ironridge source map
}

function IsThunderBuddiesMapSetup()
    local path=GetString("game.levelpath"):lower():gsub("\\","/")
    if path:match("([^/:]+)$")~="main.xml" then return false end
    local level=GetString("game.levelid"):lower()
    local id=path:match("/1167630/(%d+)/") or level:match("^steam%-(%d+)$")
    if worksiteMenus[id] then return true end
    return level:find("local-thunder-buddies-",1,true)==1
        or path:find("/thunder_buddies_",1,true)~=nil
end
