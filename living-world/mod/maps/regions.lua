local Regions = {}
LivingWorld.Regions = Regions

local adapters = {}

local function isLocal(id,path,folder)
    return id=="local-"..folder:gsub("_","-") or path:find("/"..folder.."/",1,true)~=nil
end

function Regions.register(id, adapter)
    assert(not adapters[id], "Region already registered: " .. id)
    adapter.id = id
    adapters[id] = adapter
end

local function work(position, title, address, owner, worker, target, hint, base, style)
    return {position=position,title=title,address=address,owner=owner,worker=worker,target=target,
        hint=hint,base=base,style=style,
        task="Remove "..target.."."}
end

function Regions.resolve(levelId, levelPath)
    local id = (levelId or ""):lower()
    local path = (levelPath or ""):lower():gsub("\\", "/")
    for _,adapter in pairs(adapters) do
        if adapter.matches(id,path) then
            return adapter, adapter.entry and adapter.entry(path),
                adapter.localFolder and isLocal(id,path,adapter.localFolder)
        end
    end
end

Regions.register("frustrum", {name="Frustrum", matches=function(id,path)
    return id == "frustrum_sandbox" or path:match("/frustrum_sandbox%.bin$") ~= nil
end})
Regions.register("oakstreet", {
    name="Oak Street",
    localFolder="thunder_buddies_living_oak_street",
    hint="Walk up to a house or the gas station for a demolition contract.",
    matches=function(id,path)
        if isLocal(id,path,"thunder_buddies_living_oak_street") then return path:match("/2025%.xml$")~=nil end
        return (id:find("3309314451",1,true)~=nil or path:find("/3309314451/",1,true)~=nil)
            and not path:match("/main%.xml$")
    end
})

Regions.register("detailedhouses", {
    name="Destructible Houses",
    localFolder="thunder_buddies_living_houses",
    hint="Walk up to a house to open a demolition contract.",
    buildingLabels={"Property One","Grandma's House"},
    matches=function(id,path)
        return isLocal(id,path,"thunder_buddies_living_houses")
            and (path:match("/semistatic%.xml$") or path:match("/dynamic%.xml$"))~=nil
    end
})

Regions.register("acacia", {
    name="Acacia Apartments",
    localFolder="thunder_buddies_acacia_apartments",
    hint="Walk up to the base of a tower to quote demolition.",
    buildingLabels={"Tower 1 · Wood","Tower 2 · Cladding","Tower 3 · Brick"},
    matches=function(id,path)
        return isLocal(id,path,"thunder_buddies_acacia_apartments") and path:match("/map%.xml$")~=nil
    end
})

Regions.register("soviet", {
    name="The Soviet Yard",
    localFolder="thunder_buddies_soviet_yard",
    hint="Approach an apartment block from the courtyard to open its contract.",
    buildingLabels={"Furnished apartment block","Secondary apartment block"},
    matches=function(id,path)
        return isLocal(id,path,"thunder_buddies_soviet_yard")
            and (path:match("/main_map%.xml$") or path:match("/main_lite%.xml$"))~=nil
    end
})

Regions.register("region", {
    name="Living World Region",
    localFolder="thunder_buddies_living_region",
    hint="Approach a property for work or open City settings to travel.",
    districts={
        {key="oak",name="Oak Street",lot="o"},
        {key="houses",name="Grandma's House",lot="s",labels=adapters.detailedhouses.buildingLabels},
        {key="acacia",name="Acacia Apartments",lot="a",labels=adapters.acacia.buildingLabels},
    },
    matches=function(id,path)
        return isLocal(id,path,"thunder_buddies_living_region") and path:match("/region%.xml$")~=nil
    end,
})

Regions.register("freeway", {
    name="Crosswind Expressway",
    localFolder="thunder_buddies_crosswind_expressway",
    hint="Approach the roadside canopy or one of the three bus shelters for a contract.",
    buildingLabels={"Roadside service canopy","Riverside bus shelter","East bus shelter","West bus shelter"},
    matches=function(id,path)
        return isLocal(id,path,"thunder_buddies_crosswind_expressway")
            and (path:match("/crosswind_expressway%.xml$") or path:match("/freeway%.xml$"))~=nil
    end
})

Regions.register("uzh", {
    name="Riverside Quarter",
    localFolder="thunder_buddies_riverside_quarter",
    hint="Walk up to an apartment entrance to quote demolition work.",
    buildingLabels={"East block · Central","East block · Corner","East block · Courtyard",
        "West block · Corner","West block · Central","West block · Courtyard"},
    matches=function(id,path)
        return isLocal(id,path,"thunder_buddies_riverside_quarter")
            and (path:match("/riverside_quarter%.xml$") or path:match("/uzhmap%.xml$"))~=nil
    end
})

Regions.register("ironridge", {
    name="Ironridge Correctional Center",
    localFolder="thunder_buddies_ironridge",
    hint="Approach the intake partitions, the vehicle bay walls, or the walls of either cell wing.",
    buildingLabels={"Intake walls","Vehicle bay shell","East cell wing shell","West cell wing shell"},
    matches=function(id,path)
        return isLocal(id,path,"thunder_buddies_ironridge") and path:match("/level%.xml$")~=nil
    end
})

Regions.register("downtown", {
    name="Downtown",
    localFolder="thunder_buddies_downtown",
    hint="Check the freight sheds and service yards behind the streets.",
    properties={
        work(1,"Freight depot strip-out","Downtown freight depot","Elena Moroz","Malik Carter","the two loading doors","Look for the warehouse near the main courtyard.",1120,"direct"),
        work(4,"Rail yard door removal","Downtown rail yard","Nadia Kovalenko","Owen Price","the old loading doors","Look along the outer industrial blocks.",980,"careful"),
        work(7,"Service warehouse refit","Downtown service warehouse","Tomas Birch","Leah Grant","the workshop doors","Check the warehouse on the far side of the service district.",1350,"practical"),
    },
    matches=function(id,path)
        return id:find("3003605335",1,true) ~= nil or path:find("/3003605335/",1,true) ~= nil
            or (isLocal(id,path,"thunder_buddies_downtown") and
                (path:match("/holovna%.xml$") or path:match("/holovnalite%.xml$"))~=nil)
    end,
    entry=function(path)
        return path:match("/main%.xml$") and {x=-1.8, y=4.2, z=7.2, heading=180} or nil
    end
})

Regions.register("moonrise", {
    name="Moonrise District",
    localFolder="thunder_buddies_moonrise_district",
    hint="Visit the metro entrance, the waterfront cafes, or either office building.",
    buildingLabels={"Metro entrance","Waterfront cafes","West office building","East office building"},
    matches=function(id,path)
        return isLocal(id,path,"thunder_buddies_moonrise_district")
            and (path:match("/beforelite%.xml$") or path:match("/before%.xml$"))~=nil
    end
})

Regions.register("sokol", {
    name="Sokol Village",
    localFolder="thunder_buddies_sokol_village",
    hint="Walk up to one of the nine houses, the gas station, or the salvage yard shed.",
    buildingLabels={"House 1","House 2","House 3","House 4","House 5","House 6",
        "House 7","House 8","House 9","Gas station shell","Salvage yard shed"},
    matches=function(id,path)
        return isLocal(id,path,"thunder_buddies_sokol_village")
            and (path:match("/sandbox%.xml$") or path:match("/christmas%.xml$") or path:match("/halloween%.xml$"))~=nil
    end
})

Regions.register("sosnowo", {
    name="Sosnowo Village",
    localFolder="thunder_buddies_sosnowo_village",
    hint="Approach one of the village houses or the roadside station canopy.",
    buildingLabels={"Red house 1","Red house 2","Red house 3","Red house 4","Red house 5","Red house 6",
        "Log house","West house 1","West house 2","West house 3","West house 4","West house 5","Roadside station canopy"},
    matches=function(id,path)
        return isLocal(id,path,"thunder_buddies_sosnowo_village") and path:match("/sosnowo%.xml$")~=nil
    end
})

Regions.register("siberian", {
    name="Siberian Village",
    localFolder="thunder_buddies_siberian_village",
    hint="Quote work at the cottage, village shop, garage, bathhouse, or school.",
    buildingLabels={"Cottage","Village shop","Garage","Bathhouse","Village school"},
    matches=function(id,path)
        return isLocal(id,path,"thunder_buddies_siberian_village") and path:match("/siberian%.xml$")~=nil
    end
})

Regions.register("voxelplaza", {
    name="Voxel Plaza",
    localFolder="thunder_buddies_voxel_plaza",
    hint="Visit the apartment towers and look in their entrances and service courts.",
    properties={
        work(2,"Tower entrance strip-out","Voxel Plaza apartment tower","Dana Brooks","Kira James","the two marked entrance doors","Look inside the ground-floor entry by the taller blocks.",860,"careful"),
        work(5,"West block access refit","Voxel Plaza west tower","Jonah Ortiz","Milo Grant","the two service doors","Check the apartment blocks on the west side.",1040,"direct"),
        work(8,"Courtyard entrance refit","Voxel Plaza courtyard tower","Simone Bell","Reed Foster","the two entry doors","Search the apartment entrances along the far blocks.",970,"practical"),
    },
    matches=function(id,path)
        return (id=="steam-2430961153" or path:find("/2430961153/",1,true) ~= nil
            or isLocal(id,path,"thunder_buddies_voxel_plaza"))
            and not path:match("/main%.xml$")
    end
})

Regions.register("fernway", {
    name="Fernway City",
    localFolder="thunder_buddies_fernway_city",
    hint="Walk the shopfronts around the market blocks and the cross streets.",
    properties={
        work(3,"Market awning removal","Fernway market storefront","Maya Chen","Rosa Ellis","the marked awning","Follow the street-level market shops.",760,"careful"),
        work(6,"Corner shop canopy removal","Fernway corner shops","Inez Flores","Samir Haddad","the old canopy","Look for the shops on the next block past the market.",940,"practical"),
        work(9,"East arcade awning removal","Fernway east arcade","Leon Mercer","Avery Stone","the marked awning","Follow the shopfronts to the end of the arcade.",810,"direct"),
    },
    matches=function(id,path)
        return id=="steam-2414398387" or path:find("/2414398387/",1,true) ~= nil
            or (isLocal(id,path,"thunder_buddies_fernway_city") and path:match("/city%.xml$")~=nil)
    end
})
