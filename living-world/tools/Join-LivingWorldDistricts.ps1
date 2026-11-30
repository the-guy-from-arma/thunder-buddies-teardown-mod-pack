param(
    [string] $ModsRoot = (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Teardown/mods'),
    [Parameter(Mandatory)][string] $Destination
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'region/roads.ps1')
$source = (Resolve-Path -LiteralPath $ModsRoot).Path
$parent = (Resolve-Path -LiteralPath (Split-Path -Parent ([IO.Path]::GetFullPath($Destination)))).Path
$target = Join-Path $parent (Split-Path -Leaf $Destination)
if (Test-Path -LiteralPath $target) { throw "Choose a new destination. The existing folder was left in place: $target" }

# Place each furnished scene as a unit. Acacia's original street faces Oak after rotation.
$districts = @(
    @{ Key='oak'; Lot='o'; Folder='thunder_buddies_living_oak_street'; Scene='2025.xml'; Title='Oak Street'; Position='0 0 0'; Spawn='35.2 2.7 -98.3' }
    @{ Key='houses'; Lot='s'; Folder='thunder_buddies_living_houses'; Scene='semistatic.xml'; Title="Grandma's House & Property One"; Position='350 0.4 -103.9' }
    @{ Key='acacia'; Lot='a'; Folder='thunder_buddies_acacia_apartments'; Scene='map.xml'; Title='Acacia Apartments'; Position='-370 4.6 -46.9'; Rotation='0 -90 0' }
)

function Read-DistrictScene($Path) {
    $document = [Xml.XmlDocument]::new()
    $document.Load($Path)
    return $document
}

function Add-Element($Parent, $Name, $Attributes) {
    $element = $Parent.OwnerDocument.CreateElement($Name)
    foreach ($attribute in $Attributes.GetEnumerator()) {
        $element.SetAttribute($attribute.Key, $attribute.Value)
    }
    [void]$Parent.AppendChild($element)
    return $element
}

function Copy-DistrictFiles($Folder, $Output, $District) {
    $prefix = "MOD/districts/$($District.Key)/"
    $level = [IO.Path]::GetFileNameWithoutExtension($District.Scene)
    Get-ChildItem -LiteralPath $Folder -Force |
        Where-Object Name -notin 'info.txt','id.txt','main.xml','living-world-preview','living-world-city.txt','living_world_launch.lua','living_world_launcher_data.lua' |
        ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $Output -Recurse }
    foreach ($file in Get-ChildItem -LiteralPath $Output -Recurse -File) {
        if ($file.Extension -notin '.lua','.xml') { continue }
        $original = [IO.File]::ReadAllText($file.FullName)
        $updated = $original -creplace '(?<![\w/])MOD[/\\]', $prefix -creplace '(?<![\w/])LEVEL[/\\]', "$prefix$level/"
        if ($updated -cne $original) { [IO.File]::WriteAllText($file.FullName,$updated) }
    }
}

$credits = foreach ($district in $districts) {
    $folder = Join-Path $source $district.Folder
    foreach ($file in $district.Scene,'info.txt','living-world-city.txt') {
        if (!(Test-Path -LiteralPath (Join-Path $folder $file) -PathType Leaf)) {
            throw "Install the Living World edition of $($district.Title) first. Missing $file in $folder."
        }
    }
    $credit = Get-Content -LiteralPath (Join-Path $folder 'info.txt') | Select-String 'Original map by (.+)' | Select-Object -First 1
    if (!$credit) { throw "Missing creator credit for $($district.Title)." }
    "$($district.Title) - $($credit.Matches[0].Groups[1].Value) (Workshop $(Get-Content -LiteralPath (Join-Path $folder 'living-world-city.txt') -TotalCount 1))"
}

$stage = Join-Path $parent ('.living-world-merge-' + [guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $stage)
$merged = [Xml.XmlDocument]::new()
$merged.LoadXml('<scene version="2.0.1" shadowVolume="400 150 400"><script file="main.lua"/><script file="sandbox.lua"/></scene>')
$root = $merged.DocumentElement
foreach ($district in $districts) {
    $folder = Join-Path $source $district.Folder
    $assets = Join-Path $stage "districts/$($district.Key)"
    [void](New-Item -ItemType Directory -Path $assets)
    Copy-DistrictFiles $folder $assets $district
    $scene = Read-DistrictScene (Join-Path $assets $district.Scene)

    # A level has one active global environment and one active player start.
    $environment = $scene.SelectSingleNode('//environment[not(ancestor::*[@layer])]')
    if (!$environment) { $environment = $scene.SelectSingleNode('//environment') }
    if (!$environment) { throw "Could not find the original lighting for $($district.Title)." }
    $lighting = Add-Element $root 'group' @{ name="$($district.Title) lighting"; layer="look_$($district.Key)" }
    $look = $merged.ImportNode($environment,$true)
    $look.RemoveAttribute('pos')
    [void]$lighting.AppendChild($look)

    $spawn = if ($district.Spawn) {
        $scene.SelectSingleNode("//spawnpoint[@pos='$($district.Spawn)']")
    } else { $scene.SelectSingleNode('//spawnpoint') }
    if (!$spawn) { throw "Could not find the original entry point for $($district.Title)." }
    $group = Add-Element $root 'group' @{ name=$district.Title; pos=$district.Position }
    if ($district.Rotation) { $group.SetAttribute('rot',$district.Rotation) }
    $entry = @{name=$district.Title; pos=$spawn.GetAttribute('pos'); rot=$spawn.GetAttribute('rot')}
    $starting = Add-Element $group 'group' @{ layer="start_$($district.Key)" }
    $null = Add-Element $starting 'spawnpoint' $entry
    $entry.tags = "lw_district_entry_$($district.Key)"
    $null = Add-Element $group 'location' $entry
    $null = Add-Element $group 'location' @{ tags="lw_district_origin_$($district.Lot)" }

    foreach ($node in @($scene.SelectNodes('//environment|//boundary|//spawnpoint|//script[@file="main.lua" or @file="sandbox.lua"]'))) {
        [void]$node.ParentNode.RemoveChild($node)
    }
    $streetLife = $scene.SelectSingleNode('/scene/script[@file="MOD/districts/oak/living_world_oak_street.lua"]')
    if ($streetLife) {
        # Apply the layer to the group so the script itself is absent when street life is off.
        $streetLifeGroup = $scene.CreateElement('group')
        $streetLifeGroup.SetAttribute('name','Street life')
        $streetLifeGroup.SetAttribute('layer','LWStreetLife')
        $marker = $streetLife.SelectSingleNode('location[@tags="lw_oak_life"]')
        if ($marker) { $marker.RemoveAttribute('layer') }
        [void]$streetLife.ParentNode.ReplaceChild($streetLifeGroup,$streetLife)
        [void]$streetLifeGroup.AppendChild($streetLife)
    }
    foreach ($node in $scene.SelectNodes('//*[@layer]')) {
        $layers = ($node.GetAttribute('layer') -split '\s+' | Where-Object { $_ } | ForEach-Object {
            $_ -replace '^(-?)(.+)$', ('$1' + $district.Key + '_$2')
        }) -join ' '
        $node.SetAttribute('layer',$layers)
    }
    foreach ($node in $scene.DocumentElement.ChildNodes) {
        if ($node -is [Xml.XmlElement]) { [void]$group.AppendChild($merged.ImportNode($node,$true)) }
    }
    Write-Host "Placed $($district.Title) at $($district.Position) using $($district.Scene)."
}
Add-RegionRoads $root
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'region/pavement.lua') -Destination (Join-Path $stage 'region-pavement.lua')
$merged.Save((Join-Path $stage 'region.xml'))
$null = Read-DistrictScene (Join-Path $stage 'region.xml')

$launcher = Join-Path $PSScriptRoot 'launcher'
Copy-Item -LiteralPath (Join-Path $launcher 'living_world_launch.lua'),(Join-Path $launcher 'living_world_shade.png') -Destination $stage
Copy-Item -LiteralPath (Join-Path $launcher 'map-setup.lua') -Destination (Join-Path $stage 'living_world_launcher_data.lua')
$logo = Join-Path $PSScriptRoot '../mod/gfx/thunder-buddies.png'
if (!(Test-Path -LiteralPath $logo)) { $logo = Join-Path $PSScriptRoot '../thunder_buddies_living_world/gfx/thunder-buddies.png' }
Copy-Item -LiteralPath $logo -Destination (Join-Path $stage 'living_world_studio.png')
$oak = Join-Path $source $districts[0].Folder
$preview = Get-ChildItem -LiteralPath $oak -Filter 'living_world_map_preview.*' -File | Select-Object -First 1
if (!$preview) { throw 'The Oak Street edition is missing its site preview.' }
Copy-Item -LiteralPath $preview.FullName -Destination $stage
$main = Read-DistrictScene (Join-Path $launcher 'main.xml')
$script = $main.SelectSingleNode('/scene/script')
$script.SetAttribute('param0','map=region')
$script.SetAttribute('param1',"preview=MOD/$($preview.Name)")
$main.Save((Join-Path $stage 'main.xml'))
$credits | Set-Content -LiteralPath (Join-Path $stage 'MAP-CREDITS.txt') -Encoding utf8
@"
name = Thunder Buddies: Living World - Connected Region
author = Thunder Buddies Studios
description = Take on construction work in a small town. Drive down tree-lined Oak Street, visit Grandma's house in a quiet neighborhood, or head to the three furnished towers at Acacia Apartments.
tags = map
[noupload]
"@ | Set-Content -LiteralPath (Join-Path $stage 'info.txt') -Encoding utf8
$built = (Resolve-Path -LiteralPath $stage).Path
if ((Split-Path -Parent $built) -ne $parent) { throw 'The staging directory is outside the destination parent.' }
Move-Item -LiteralPath $built -Destination $target
Write-Host "Connected region assembled at $target"
