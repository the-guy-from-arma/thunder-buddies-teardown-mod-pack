local VoxelControls={prefix="level.thunderbuddies.livingworld.voxelplaza."}
LivingWorld.VoxelControls=VoxelControls

VoxelControls.groups={
    {name="Lighting",description="Original building, street and garage lighting controls.",
        {"building_lights","Building lights"},{"street_lights","Street lights"},{"parking_lights","Parking lights"},
        {"remove_parking_lights","Remove parking lights"},{"light_help","Player lantern"},{"cinematic","Cinematic bars"},
        {"rotate_slow","Rotate sky slowly"},{"rotate_medium","Medium sky rotation"},{"rotate_fast","Rotate sky quickly"},
        {"auto_sun","Automatic sun"},{"stop_rotation","Stop sky rotation"},{"retro_fx","2008 color grade"},
        {"ultra_on","Ultra weather graphics"},{"ultra_off","Default weather graphics"}},
    {name="Weather FX",description="Cycle the original map’s intensity levels and effects.",
        {"lightning","Toggle lightning"},{"wind","Cycle wind strength"},{"rain","Cycle rain strength"},
        {"snow","Cycle snowfall"},{"wetness","Cycle surface wetness"},{"fire_rain","Cycle fire rain / trees"},
        {"next_weather","Next original sky"},{"pause","Pause original map effects"}},
    {name="Sky archive",description="Named sky presets from the map’s original color strip.",
        {"sunrise","Sunrise"},{"bright_sunrise","Bright sunrise"},{"sunny","Sunny"},{"desert_day","Desert day"},
        {"sunset","Sunset"},{"dark_sunset","Dark sunset"},{"night","Night"},{"storm","Storm night"},
        {"foggy","Foggy"},{"rain_preset","Rain"},{"black_monday","Black Monday"},{"dark_tornado","Dark tornado"},
        {"snow_preset","Snow"},{"wind_preset","Wind"},{"sa_sunset","S.A. sunset"},{"sa_day","S.A. day"},
        {"long_night","Long night"},{"sandstorm","Sandstorm"},{"movie_sunset","Movie sunset"},
        {"cold_morning","Cold morning"},{"before_darkness","Before darkness"},{"dream_night","Dream night"},
        {"ocean_view","Ocean view"},{"park_day","Park day"}},
    {name="Tornado & tools",description="Launch the original tornado here or enable the map’s action keys.",
        {"tornado_start","Start tornado"},{"tornado_stop","Stop tornado"},
        {"keys","Legacy action keys"},{"tornado","Toggle tornado"},{"big_tornado","Large tornado"},
        {"tornado_damage","Structure damage"},{"tornado_runner","Moving tornado"},{"tornado_player","Affect player"},
        {"powers","Sandbox powers"},{"parachute","Parachute"},{"explosives_half","Explosive props ×0.5"},
        {"explosives_normal","Explosive props ×1"},{"explosives_double","Explosive props ×2"},
        {"explosives_off","Disable explosive props"}},
    {name="Demolition",description="Run the map’s existing demolition and geometry presets.",
        {"demolition_a1","Demolition A1"},{"demolition_a2","Demolition A2"},{"demolition_a3","Demolition A3"},
        {"demolition_b1","Demolition B1"},{"demolition_b2","Demolition B2"},{"modify","Cycle modification I–III"},
        {"wake_bodies","Wake dynamic bodies"}},
    {name="Cleanup & UFOs",description="Cleanup uses current map entities. UFO controls require the map’s UFO option.",
        {"broken_cars","Remove broken cars"},{"props","Remove street props"},{"lamp_posts","Remove lamp posts"},
        {"robots","Remove robots"},{"chopper","Remove helicopter"},{"ufo_small","Small UFO attack"},
        {"ufo_fast","Fast UFO attack"},{"ufo_heavy","Heavy UFO attack"},{"ufo_one","Activate aimed-at UFO"},
        {"ufo_delete","Remove UFOs"},{"music","Cycle original music"}},
}

local valid={}
for _,group in ipairs(VoxelControls.groups) do
    for _,control in ipairs(group) do valid[control[1]]=true end
end

function VoxelControls.status()
    local prefix=VoxelControls.prefix
    if not GetBool(prefix.."ready") then return end
    return {active=GetBool(prefix.."active"),keys=GetBool(prefix.."keys"),tornado=GetBool(prefix.."tornado"),result=GetString(prefix.."result")}
end

function VoxelControls.request(control)
    local prefix=VoxelControls.prefix
    if not valid[control] or not GetBool(prefix.."ready") then return false end
    SetString(prefix.."action",control)
    return true
end
