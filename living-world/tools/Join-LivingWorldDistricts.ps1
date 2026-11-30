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

# Every placement is a rigid translation of the entire furnished scene.
$districts = @(
    @{ Key='oak'; Lot='o'; Folder='thunder_buddies_living_oak_street'; Scene='2025.xml'; Title='Oak Street'; Position='0 0 0'; Spawn='35.2 2.7 -98.3' }
    @{ Key='houses'; Lot='s'; Folder='thunder_buddies_living_houses'; Scene='semistatic.xml'; Title="Grandma's House & Property One"; Position='470 0.4 -103.9' }
    @{ Key='acacia'; Lot='a'; Folder='thunder_buddies_acacia_apartments'; Scene='map.xml'; Title='Acacia Apartments'; Position='-500 0.8 -170' }
    @{ Key='downtown'; Lot='d'; Folder='thunder_buddies_downtown'; Scene='holovna.xml'; Title='Downtown'; Position='0 0 -660'; EnvironmentLayer='default' }
    @{ Key='voxel'; Lot='v'; Folder='thunder_buddies_voxel_plaza'; Scene='level.xml'; Title='Voxel Plaza'; Position='0 0 400' }
    @{ Key='fernway'; Lot='f'; Folder='thunder_buddies_fernway_city'; Scene='city.xml'; Title='Fernway City'; Position='490 0 -610' }
    @{ Key='soviet'; Lot='y'; Folder='thunder_buddies_soviet_yard'; Scene='main_MAP.xml'; Title='The Soviet Yard'; Position='-490 0 -610' }
)

function Read-DistrictScene($Path) {
    $document = [Xml.XmlDocument]::new()
    # Teardown voxscript parameters can contain punctuation that XML attribute names disallow.
    $sourceText = [IO.File]::ReadAllText($Path)
    $sourceText = [regex]::Replace($sourceText, '<parameters(?=\s|/|>)(?:[^"<>]|"[^"]*")*>', {
        param($node)
        [regex]::Replace($node.Value, '(\s+)([^\s=<>]+)(\s*=\s*"[^"]*")', {
            param($attribute)
            $name = [Xml.XmlConvert]::EncodeLocalName($attribute.Groups[2].Value)
            $attribute.Groups[1].Value + $name + $attribute.Groups[3].Value
        })
    })
    $document.LoadXml($sourceText)
    return $document
}

function Save-RegionScene($Scene, $Path) {
    $sourceText = [regex]::Replace($Scene.OuterXml, '<parameters(?=\s|/|>)(?:[^"<>]|"[^"]*")*>', {
        param($node)
        [regex]::Replace($node.Value, '(\s+)([^\s=<>]+)(\s*=\s*"[^"]*")', {
            param($attribute)
            $name = [Xml.XmlConvert]::DecodeName($attribute.Groups[2].Value)
            $attribute.Groups[1].Value + $name + $attribute.Groups[3].Value
        })
    })
    [IO.File]::WriteAllText($Path,$sourceText)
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
$merged.LoadXml('<scene version="2.0.1" shadowVolume="409.6 150 409.6"><script file="main.lua"/><script file="sandbox.lua"/></scene>')
$root = $merged.DocumentElement
foreach ($district in $districts) {
    $folder = Join-Path $source $district.Folder
    $assets = Join-Path $stage "districts/$($district.Key)"
    [void](New-Item -ItemType Directory -Path $assets)
    Copy-DistrictFiles $folder $assets $district
    $scene = Read-DistrictScene (Join-Path $assets $district.Scene)

    # A level has one active global environment and one active player start.
    $environment = if ($district.EnvironmentLayer) {
        $scene.SelectSingleNode("//group[@layer='$($district.EnvironmentLayer)']/environment")
    } else { $scene.SelectSingleNode('//environment[not(ancestor::*[@layer])]') }
    if (!$environment) { $environment = $scene.SelectSingleNode('//environment') }
    if (!$environment) { throw "Could not find the original lighting for $($district.Title)." }
    $lighting = Add-Element $root 'group' @{ name="$($district.Title) lighting"; layer="look_$($district.Key)" }
    $look = $merged.ImportNode($environment,$true)
    $look.RemoveAttribute('pos')
    [void]$lighting.AppendChild($look)
    foreach ($post in $environment.ParentNode.SelectNodes('./postprocessing')) {
        [void]$lighting.AppendChild($merged.ImportNode($post,$true))
    }

    $spawn = if ($district.Spawn) {
        $scene.SelectSingleNode("//spawnpoint[@pos='$($district.Spawn)']")
    } else { $scene.SelectSingleNode('//spawnpoint') }
    if (!$spawn) { throw "Could not find the original entry point for $($district.Title)." }
    $group = Add-Element $root 'group' @{ name=$district.Title; pos=$district.Position }
    $entry = @{name=$district.Title; pos=$spawn.GetAttribute('pos'); rot=$spawn.GetAttribute('rot')}
    $ancestors = [Collections.Generic.Stack[Xml.XmlElement]]::new()
    for ($ancestor=$spawn.ParentNode;$ancestor -ne $scene.DocumentElement;$ancestor=$ancestor.ParentNode) {
        $ancestors.Push($ancestor)
    }
    $entryGroup = $group
    foreach ($ancestor in $ancestors) {
        $entryGroup = Add-Element $entryGroup 'group' @{pos=$ancestor.GetAttribute('pos'); rot=$ancestor.GetAttribute('rot')}
    }
    $starting = Add-Element $entryGroup 'group' @{ layer="start_$($district.Key)" }
    $null = Add-Element $starting 'spawnpoint' $entry
    $entry.tags = "lw_district_entry_$($district.Key)"
    $null = Add-Element $entryGroup 'location' $entry
    $null = Add-Element $group 'location' @{ tags="lw_district_origin_$($district.Lot)" }

    foreach ($node in @($scene.SelectNodes('//environment|//postprocessing|//boundary|//spawnpoint|//script[@file="main.lua" or @file="sandbox.lua"]'))) {
        [void]$node.ParentNode.RemoveChild($node)
    }
    if ($district.Key -eq 'voxel') {
        # The standalone trigger spans 2 km. Confine its dynamic debris cleanup to the plaza.
        $cleanup = $scene.SelectSingleNode('//trigger[@tags="debriscleanup"]')
        if ($cleanup) {
            $cleanup.SetAttribute('pos','-30.6 0.2 14.7')
            $cleanup.SetAttribute('size','220 10 220')
        }
        foreach ($instance in $scene.SelectNodes('//instance[starts-with(@file,"MOD/districts/voxel/robot/mech-")]')) {
            $file = Split-Path -Leaf $instance.GetAttribute('file')
            if (!(Test-Path -LiteralPath (Join-Path $assets "robot/$file")) -and
                (Test-Path -LiteralPath (Join-Path $assets "robot/spawn_robots/$file"))) {
                $instance.SetAttribute('file',"MOD/districts/voxel/robot/spawn_robots/$file")
            }
        }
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
$routes = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'region/road-layout.json') -Raw | ConvertFrom-Json
Add-RegionRoads $root $routes
Save-RegionScene $merged (Join-Path $stage 'region.xml')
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
name = Thunder Buddies: Living World - Region Development Build
author = Thunder Buddies Studios
description = Full-detail development build with seven original districts and a draft road between Oak Street and Grandma's House. District travel is available in the Fieldbook. $($credits -join '; ')
tags = map
[noupload]
"@ | Set-Content -LiteralPath (Join-Path $stage 'info.txt') -Encoding utf8
$built = (Resolve-Path -LiteralPath $stage).Path
if ((Split-Path -Parent $built) -ne $parent) { throw 'The staging directory is outside the destination parent.' }
Move-Item -LiteralPath $built -Destination $target
Write-Host "Region development build assembled at $target"
