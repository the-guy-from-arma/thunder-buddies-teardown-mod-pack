MapSetup={}

local function option(label,hint,choices)
    return {label=label,hint=hint,choices=choices}
end

local function toggle(label,hint,on,off)
    return option(label,hint,{{"On",on},{"Off",off}})
end

local oakProperties={}
for _,number in ipairs({15,16,17,18,20,22,24,25,26,27,28,"GAS"}) do
    local label=number=="GAS" and "Gas station" or number.." Oak St."
    oakProperties[#oakProperties+1]=option(label,nil,{{"Furnished",number.."Furniture"},{"Unfurnished",number.."Unfurnished"}})
end

MapSetup.maps={
    oak={
        name="Oak Street",
        description="Eleven homes and a gas station with individual furnishings, working lights, and hidden utilities.",
        scene="2025.xml",
        flyover={center={39,8,-91}, angle=-149, sweep=119, radius=54, height=50, approach=9, descent=14, drift=-9},
        layers="OutofBounds 15Finish 16Finish 17Finish 18Finish 20Finish 22Finish 24Finish 24Addition 25Finish 26Finish 27Finish 28Finish Quest",
        pages={
            {name="Utilities",options={
                toggle("Interior wiring","Model the wires hidden inside walls.","WIRE","WIRLite"),
                toggle("Overhead utility wires","Keep the utility poles in either mode.","Utility","UTLlite"),
                toggle("Traffic lights","Cycle the intersection signals.","Traffic","TRAlite"),
                option("Season","Use the map's original seasonal environment.",{{"Standard","HolLite"},{"Winter","Holiday"}}),
            }},
            {name="Furnishings",columns=2,options=oakProperties},
            {name="Street life",options={
                toggle("Traffic and residents","Add two drivers and four pedestrians.","LWStreetLife",""),
            }},
        },
    },
    houses={
        name="Semi-Realistic Destructible Houses",
        flyover={center={26,4,11}, angle=37, sweep=110, radius=66, height=53, approach=12, descent=13},
        description="Two furnished homes with modeled framing, basements, and working electrical systems.",
        pages={{name="Site setup",options={
            option("Building physics","Light mode uses less CPU during large collapses.",{{"Lighter","semistatic.xml"},{"Fully dynamic","dynamic.xml"}}),
            toggle("Property One","Include the first furnished house.","house1","nothouse1"),
            toggle("Gram's House","Include the second furnished house.","grams","notgrams"),
            toggle("Gas line","Include the map's original gas-line simulation.","gasline",""),
        }}},
    },
    downtown={
        name="Downtown",
        flyover={center={-60,13,89}, angle=15, sweep=117, radius=99, height=70, approach=13, descent=12},
        description="Street-level work orders on city blocks, warehouses, and service yards.",
        pages={{name="Site setup",options={
            option("Scene detail","Lite mode uses the same career properties.",{{"Full","holovna.xml"},{"Lite","holovnaLITE.xml"}}),
            option("Weather and light","Choose one of the map's original street presets.",{
                {"Clear day","default summer"},{"Overcast","pasmurka summer"},{"Morning","ranok summer"},{"Evening","vechir summer"},
                {"Night","nich summer"},{"Winter","winter"},{"Autumn","autumn"},
            }),
        }}},
    },
    voxel={
        name="Voxel Plaza",
        flyover={center={-7,28,3}, angle=28, sweep=122, radius=115, height=89, approach=18, descent=14},
        description="Apartment towers, storefronts, and courtyards with a choice of furnished interiors.",
        scene="level.xml",
        pages={{name="Site setup",options={
            option("Interiors","Both variants share the same career lots.",{{"Furnished","buildFree+"},{"Exterior only","buildFree"}}),
            option("Weather and light","Choose the street environment before entry.",{
                {"Map daylight",""},{"Sunny","Sunny"},{"Sunrise","Sunrise"},{"Sunset","Sunset"},{"Night","Night"},
                {"Rain","Rain"},{"Storm","Storm"},{"Snow","Snow"},{"Wind","Wind"},{"Fog","Foggy"},
            }),
            toggle("Street props","Include street furniture and outdoor details.","street_props",""),
            toggle("Underground cleanup","Use the map's original underground cleanup.","underground_cleaner",""),
        }}},
    },
    fernway={
        name="Fernway City",
        flyover={center={14,45,-20}, angle=-145, sweep=116, radius=149, height=181, approach=18, descent=15},
        description="Explore market storefronts, tower blocks, and the surrounding residential streets.",
        scene="city.xml",
        pages={{name="Site setup",options={
            option("District","The apartment layout omits some full-city properties.",{{"Full city",""},{"Apartments","original"}}),
            option("Weather and light","Sets the starting conditions for this visit.",{
                {"Map default",""},{"Clear day","lw_clear_day"},{"Clear night","lw_clear_night"},
                {"Rainy day","lw_rain_day"},{"Rainy night","lw_rain_night"},
            }),
        }}},
    },
}

function MapSetup.destination(map,selection)
    local scene=map.scene
    local layers={map.layers or ""}
    local index=0
    for _,page in ipairs(map.pages) do
        for _,field in ipairs(page.options) do
            index=index+1
            local key=tonumber(selection:sub(index,index),16)
            local choice=key and field.choices[key]
            if not choice then return end
            if not scene then scene=choice[2]
            elseif choice[2]~="" then layers[#layers+1]=choice[2] end
        end
    end
    if #selection~=index then return end
    return "MOD/"..scene,table.concat(layers," "):gsub("^%s+","")
end
