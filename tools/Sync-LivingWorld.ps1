param([Parameter(Mandatory)][string] $LivingWorldRoot)

$ErrorActionPreference='Stop'
$source=(Resolve-Path -LiteralPath $LivingWorldRoot).Path
$pack=(Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$edition=Join-Path $pack 'living-world'
$crew=Join-Path $pack 'mods/oak_crew_online'
$target=Join-Path $crew 'living-world'
New-Item -ItemType Directory -Path $edition,$target,(Join-Path $crew 'gfx/fleet') -Force | Out-Null

foreach ($item in 'mod','tools','README.md','CHANGELOG.md','DEVELOPMENT_STATUS.md','ROADMAP.md','LICENSE') {
    Copy-Item -LiteralPath (Join-Path $source $item) -Destination $edition -Recurse -Force
}
# The multiplayer contract renderer adds assign/release controls and is maintained in Crew.
foreach ($file in 'core/world.lua','careers/building.lua','persistence/slots.lua','world/camera-input.lua','world/survey.lua','ui/navigation.lua','PHOTO-CREDITS.txt') {
    Copy-Item -LiteralPath (Join-Path $source "mod/$file") -Destination $target -Force
}
foreach ($file in 'construction/tool-inventory.lua','maps/map-setup-state.lua') {
    Copy-Item -LiteralPath (Join-Path $source "mod/$file") -Destination $target -Force
    Copy-Item -LiteralPath (Join-Path $source "mod/$file") -Destination (Join-Path $pack 'mods/oak_admin_tools') -Force
}
Copy-Item -LiteralPath (Join-Path $source 'mod/world/camera-input.lua') -Destination (Join-Path $pack 'mods/oak_admin_tools') -Force
Copy-Item -LiteralPath (Join-Path $source 'LICENSE') -Destination $target -Force
Copy-Item -LiteralPath (Join-Path $source 'mod/gfx/thunder-buddies.png') -Destination (Join-Path $crew 'gfx') -Force
Copy-Item -Path (Join-Path $source 'mod/gfx/fleet/*.jpg') -Destination (Join-Path $crew 'gfx/fleet') -Force
