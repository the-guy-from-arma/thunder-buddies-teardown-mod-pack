param(
    [Parameter(Mandatory)] [string] $Source,
    [Parameter(Mandatory)] [string] $Destination
)

$ErrorActionPreference = 'Stop'
$original = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $Source)).Replace([string][char]13, '')
$newline = [string][char]10
$tab = [string][char]9
$draw = [regex]::Match($original, '(?ms)^function draw\(\)[^\n]*\n.*?^end(?=\n\n)')
if (-not $draw.Success) { throw 'The original Voxel Plaza controls function could not be located.' }
$start = $draw.Value.IndexOf('UiTranslate(385,70)')
$finish = $draw.Value.LastIndexOf($newline + $tab + $tab + 'end' + $newline + $tab + 'end' + $newline + 'end')
if ($start -lt 0 -or $finish -le $start) { throw 'The original Voxel Plaza control layout changed.' }
$actions = $draw.Value.Substring($start, $finish - $start)
$slots = @(
    'light_help','cinematic','lightning',
    'wind','wind','wind','wind','wind',
    'rain','rain','rain','rain','rain','rain',
    'snow','snow','snow','snow',
    'wetness','wetness','wetness','wetness',
    'fire_rain','fire_rain','fire_rain','fire_rain','fire_rain',
    'building_lights','street_lights','parking_lights','remove_parking_lights',
    'rotate_slow','rotate_medium','rotate_fast','auto_sun','stop_rotation',
    'powers','parachute','tornado','big_tornado','tornado_damage','tornado_runner','tornado_player',
    'cleanup_help_a','cleanup_help_b','broken_cars','props','lamp_posts','robots','chopper',
    'explosives_half','explosives_normal','explosives_double','explosives_off',
    'ufo_small','ufo_fast','ufo_heavy','ufo_one','ufo_delete',
    'demolition_a1','demolition_a2','demolition_a3','demolition_b1','demolition_b2',
    'modify','modify','modify','wake_bodies','music','ultra_off','ultra_on',
    'sunrise','bright_sunrise','sunny','desert_day','sunset','dark_sunset','night','storm',
    'foggy','rain_preset','black_monday','dark_tornado','snow_preset','wind_preset',
    'sa_sunset','sa_day','long_night','sandstorm','movie_sunset','cold_morning',
    'before_darkness','dream_night','ocean_view','park_day','retro_fx'
)
$symbol = [string][char]0x00ba
$expected = @($symbol) + (@('=') * 26) + @(
    'BUILDINGS','STREET','PARKING','/Delete','1','2','3','@','OFF','ENABLE/DISABLE','PARACHUTE',
    'ON/OFF','Big','Destroy()','Runner()','AffectPlayer()',$symbol,$symbol,'Broken cars','Props','Lamp Posts',
    'Robots','Chopper','x0.5','x1','x2','Disable (CTRL+ALT)','Small Attack','Fast Attack','Heavy Attack',
    'One','Delete','A1 /','A2 /','A3','B1 /','B2','Modify  I','Modify  II','Modify  III','^^^','&',
    'Disable','Enable'
) + (@('IiI') * 24) + @("'08 Fx")
$buttonPattern = '(?m)^(?<indent>[ \t]*)(?<lead>if|elseif)(?<before>[^\n]*?)UiTextButton\("(?<label>[^"]+)",\s*\d+,\s*\d+\)(?<after>[^\n]*?\bthen)[ \t]*$'
$buttons = [regex]::Matches($actions, $buttonPattern)
if ($buttons.Count -ne $slots.Count -or $buttons.Count -ne $expected.Count) {
    throw "The Voxel Plaza controls changed. Found $($buttons.Count) of $($slots.Count) expected branches."
}
for ($index = $buttons.Count - 1; $index -ge 0; $index--) {
    $button = $buttons[$index]
    if ($button.Groups['label'].Value -cne $expected[$index]) { throw "Unexpected Voxel Plaza control at position $($index+1)." }
    $id = $slots[$index]
    $indent = $button.Groups['indent'].Value
    $replacement = $indent + $button.Groups['lead'].Value + $button.Groups['before'].Value +
        '(action == "' + $id + '")' + $button.Groups['after'].Value + $newline + $indent + $tab + 'lwApplied = true'
    # The two unlabeled delete buttons use fixed handles from a legacy level load.
    # Handles can point at different entities in an edited city. Keep those branches unreachable.
    if ($id -like 'cleanup_help_*') {
        $replacement = $indent + $button.Groups['lead'].Value + ' false then'
    }
    $actions = $actions.Remove($button.Index, $button.Length).Insert($button.Index, $replacement)
}
$actions = [regex]::Replace($actions, '(?m)^[ \t]*Ui(?:ButtonImageBox|Color|Font|Height|ImageBox|MakeInteractive|Pop|Push|Rect|Text|Translate|Width)\([^\n]*\)[ \t]*\n?', '')
$actions = [regex]::Replace($actions, 'UiIsMouseInRect\([^\n]*?\)', 'false')
if ($actions -match '\bUi[A-Z]\w*\(') { throw 'Unexpected drawing API in the adapted Voxel Plaza actions.' }

$header = @'
local lwPrefix = "level.thunderbuddies.livingworld.voxelplaza."
local lwInputPressed, lwInputDown = InputPressed, InputDown
local lwLegacyKeys, lwCycleWeather, lwTornadoRequest = false, false, nil
local function lwAllowsKeys()
    return lwLegacyKeys and not GetBool(lwPrefix .. "block_keys")
end
local function InputPressed(key)
    if key == remap_F8 then return false end
    if key == remap_F7 then return lwCycleWeather or (lwAllowsKeys() and lwInputPressed(key)) end
    if key == remap_z and lwTornadoRequest then return true end
    return lwAllowsKeys() and lwInputPressed(key)
end
local function InputDown(key)
    return lwAllowsKeys() and lwInputDown(key)
end
'@
$actionCode = 'local function lwAction(action)' + $newline + 'local lwApplied = false' + $newline + $actions +
    $newline + 'return lwApplied' + $newline + 'end'
$adapted = $original.Remove($draw.Index, $draw.Length).Insert($draw.Index, $actionCode)
$adapted = $adapted.Insert($adapted.IndexOf($newline) + 1, $header + $newline)
$adapted = [regex]::Replace($adapted, '(?m)^\s*SetBool\("disabled_by_VoxeIPIaza", true\)\s*\n', $newline)
$adapted = [regex]::Replace($adapted, '(?m)^\s*SetString\("hud\.notification", "Press "\.\. remap_F8 \s*\.\." enable the keys"\)\s*\n', $newline)
$adapted = $adapted.Replace('if PauseMenuButton("Voxel Plaza") then','if false then')
$footer = @'
local lwInit, lwTick, lwUpdate = init, tick, update
local lwStarted, lwActive = false, false
function init()
    SetBool(lwPrefix .. "ready", true)
end

local function lwRun(action)
    if action == "pause" then
        lwActive, menu, cinematic = false, false, false
        tornado.active = false
        SetBool(lwPrefix .. "tornado", false)
        SetBool(lwPrefix .. "active", false)
        return
    end
    if not lwStarted then
        local ok, errorText = pcall(lwInit)
        if not ok then
            DebugPrint("Living World Voxel Plaza init: " .. tostring(errorText))
            SetString(lwPrefix .. "result", "Original map controls could not initialize.")
            return
        end
        lwStarted = true
    end
    lwActive, menu = true, true
    SetBool(lwPrefix .. "active", true)
    if action == "keys" then
        lwLegacyKeys = not lwLegacyKeys
        SetBool(lwPrefix .. "keys", lwLegacyKeys)
        return
    end
    if action == "next_weather" then
        lwCycleWeather = true
        return
    end
    if action == "tornado_start" or action == "tornado_stop" then
        local start = action == "tornado_start"
        if start == (tornado.active == true) then
            SetString(lwPrefix .. "result", start and "A tornado is already active." or "No tornado is active.")
        else
            tornado_ON = true
            lwTornadoRequest = action
        end
        return
    end
    local before = GetString("hud.notification")
    local ok, applied = pcall(lwAction, action)
    if not ok then
        DebugPrint("Living World Voxel Plaza action " .. action .. ": " .. tostring(applied))
        SetString(lwPrefix .. "result", "The original map could not apply that control.")
    elseif not applied then
        SetString(lwPrefix .. "result", "This control is unavailable with the current map options.")
    else
        local after = GetString("hud.notification")
        SetString(lwPrefix .. "result", after ~= before and after:gsub("%s+", " ") or "Map control applied.")
    end
end

function tick(dt)
    local action = GetString(lwPrefix .. "action")
    if action ~= "" then
        ClearKey(lwPrefix .. "action")
        SetString(lwPrefix .. "result", "")
        lwRun(action)
    end
    if lwActive then
        lwTick(dt)
        if lwTornadoRequest then
            local started = lwTornadoRequest == "tornado_start"
            SetString(lwPrefix .. "result", started and (tornado.active and "Tornado started." or "No tornado trigger was available.") or "Tornado stopped.")
            lwTornadoRequest = nil
        end
        if GetBool(lwPrefix .. "tornado") ~= (tornado.active == true) then
            SetBool(lwPrefix .. "tornado", tornado.active == true)
        end
        if lwCycleWeather then
            lwCycleWeather = false
            SetString(lwPrefix .. "result", GetString("hud.notification"):gsub("%s+", " "))
        end
    end
end

function update(dt)
    if lwActive then lwUpdate(dt) end
end

function draw()
    if not lwActive or not cinematic or GetBool(lwPrefix .. "block_keys") then return end
    local height = math.min(UiHeight() * .10, 100)
    UiPush()
    UiColor(0,0,0)
    UiRect(UiWidth(),height)
    UiTranslate(0,UiHeight()-height)
    UiRect(UiWidth(),height)
    UiPop()
end
'@
[IO.File]::WriteAllText([IO.Path]::GetFullPath($Destination), $adapted + $newline + $footer + $newline)
