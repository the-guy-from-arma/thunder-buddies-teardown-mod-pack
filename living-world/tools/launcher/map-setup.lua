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
        name="Grandma's House & Property One",
        flyover={center={26,4,11}, angle=37, sweep=110, radius=66, height=53, approach=12, descent=13},
        description="Two furnished homes with modeled framing, basements, and working electrical systems.",
        pages={{name="Site setup",options={
            option("Building physics","Light mode uses less CPU during large collapses.",{{"Lighter","semistatic.xml"},{"Fully dynamic","dynamic.xml"}}),
            toggle("Property One","Include the first furnished house.","house1","nothouse1"),
            toggle("Grandma's House","Include the furnished house with a basement and garage.","grams","notgrams"),
            toggle("Gas line","Include the map's original gas-line simulation.","gasline",""),
        }}},
    },
    acacia={
        name="Acacia Apartments",
        scene="map.xml",
        flyover={center={4,32,11}, angle=-121, sweep=100, radius=112, height=99, approach=14, descent=18},
        description="Three apartment towers with working elevators, furnished floors, and underground parking.",
        pages={{name="Apartment towers",options={
            option("Tower 1 · Wood","Choose the tower and its furnishings.",{
                {"Furnished","tower-wood tower-wood-furniture"},{"Empty","tower-wood"},{"Closed",""},
            }),
            option("Tower 2 · Cladding","Choose the tower and its furnishings.",{
                {"Furnished","tower-cladding tower-cladding-furniture"},{"Empty","tower-cladding"},{"Closed",""},
            }),
            option("Tower 3 · Brick","Choose the tower and its furnishings.",{
                {"Furnished","tower-brick tower-brick-furniture"},{"Empty","tower-brick"},{"Closed",""},
            }),
        }}},
    },
    soviet={
        name="The Soviet Yard",
        flyover={center={53,8,0}, angle=-107, sweep=100, radius=91, height=57, approach=13, descent=11},
        description="A residential courtyard with furnished flats, working lights, garages, and a playground.",
        layers="FIRE GARAGES GAS HEAT STATION TRANSFORM VILLAGE WATER",
        pages={{name="Site setup",options={
            option("Map detail","Choose the author's original map preset.",{
                {"Full","main_MAP.xml"},{"Full + extras","main_MAP.xml","EXTRA"},{"Lite","main_LITE.xml"},
            }),
            toggle("Furnished apartment block","Open the main block with its original interiors.","KHRUSHEVKA",""),
            toggle("Secondary apartment block","Include the block along the other side of the courtyard.","KHRUSHEVKA_EMPTY",""),
            option("Parked vehicles","Load the original drivable vehicles.",{{"Off",""},{"On","CARS"}}),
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
    freeway={
        name="Crosswind Expressway",
        description="Work the roadsides of a São Paulo–inspired freeway network and its cable-stayed crossing.",
        scene="crosswind_expressway.xml",
        flyover={center={-45,8,23}, angle=18, sweep=110, radius=155, height=94, approach=17, descent=18},
        pages={{name="Site setup",options={
            option("Worksite lighting","Choose the original sunset or clear daylight.",{{"Map default",""},{"Clear daylight","lw_clear_day"}}),
            option("Extra vehicles","Load the two original vehicle groups.",{{"Off",""},{"On","lw_freeway_vehicles"}}),
        }}},
    },
    uzh={
        name="Riverside Quarter",
        description="Quote apartment work in a compact riverside town with furnished interiors.",
        scene="riverside_quarter.xml",
        flyover={center={18,11,65}, angle=17, sweep=116, radius=102, height=65, approach=13, descent=15},
        pages={{name="Site setup",options={
            option("Worksite lighting","Choose the original lighting or clear daylight.",{{"Map default",""},{"Clear daylight","lw_clear_day"}}),
        }}},
    },
    ironridge={
        name="Ironridge Correctional Center",
        description="Decommission intake, the vehicle bay and two cell wings at a maximum-security complex.",
        scene="level.xml",
        layers="building",
        pages={{name="Site setup",options={
            option("Prison activity","Choose which original inmate groups to load.",{
                {"Closed for work",""},{"Yard only","AIRagdollsYard"},
                {"Cell wings only","AIRagdollsPrison"},{"Yard and cell wings","AIRagdollsYard AIRagdollsPrison"},
            }),
            option("Patrol car","Run the map's original driving routine.",{{"Off",""},{"On","AIPatrolCar"}}),
            option("Parked vehicles","Load the original parked vehicle group.",{{"Off",""},{"On","cars"}}),
            option("Facility lights","Keep the original lighting or turn the facility lights off.",{{"On",""},{"Off","nolights"}}),
        }}},
    },
    moonrise={
        name="Moonrise District",
        description="A coastal city with office towers, waterfront cafes, and a metro concourse.",
        layers="Building1 Capella_Towers FAKE Lotus_hotel SOMY_Tower cafes office4 office_1 office_2 office_3 scene no_ride",
        pages={
            {name="Worksite",options={
                option("City detail","Both layouts share the same four work orders.",{
                    {"Lite","BeforeLite.xml"},{"Full","Before.xml"},
                }),
                toggle("Lotus Hotel furnishings","Include the decorated hotel rooms.","rooms_lotus",""),
            }},
            {name="Sky & sound",options={
                option("Starting sky","Set the weather and light when you arrive.",{
                    {"Sunny","A_Sunny"},{"Sunrise","A_Sunrise"},{"Sunset","A_Sunset"},
                    {"Night","A_Night"},{"Dark sunset","A_sunset_DARK"},{"Snow","A_SNOW"},
                }),
                option("Worksite music","Enable the original soundtrack in the city.",{{"Off",""},{"On","AB_SOUND"}}),
            }},
        },
    },
    sokol={
        name="Sokol Village",
        description="Nine homes, a service station, and a salvage yard along a rural main street.",
        layers="byounds",
        pages={{name="Site setup",options={
            option("Village layout","The three seasonal layouts share work orders. Hunted is a separate sandbox mode.",{
                {"Standard","map/sandbox.xml"},{"Winter","map/christmas.xml"},{"Halloween","map/halloween.xml"},{"Hunted","map/hunted.xml"},
            }),
            option("Ragdolls","Include the figures placed around the village.",
                {{"Off","noragdolls"},{"On","ragdolls"}}),
        }}},
    },
    sosnowo={
        name="Sosnowo Village",
        description="Houses line both sides of a forest river near a sawmill and a fire station.",
        scene="sosnowo.xml",
        pages={{name="Site setup",options={
            option("Worksite lighting","Choose the original lighting or clear daylight.",
                {{"Map default",""},{"Clear daylight","lw_clear_day"}}),
        }}},
    },
    siberian={
        name="Siberian Village",
        description="A snowbound 1970s village with a school, bathhouse, and furnished small-town shops.",
        scene="siberian.xml",
        pages={{name="Site setup",options={
            option("Worksite lighting","Keep the original winter night or start in daylight.",
                {{"Winter night",""},{"Winter daylight","lw_clear_day"}}),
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
            if not scene then
                scene=choice[2]
                if choice[3] then layers[#layers+1]=choice[3] end
            elseif choice[2]~="" then layers[#layers+1]=choice[2] end
        end
    end
    if #selection~=index then return end
    return "MOD/"..scene,table.concat(layers," "):gsub("^%s+","")
end
