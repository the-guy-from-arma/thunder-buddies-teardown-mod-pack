param(
    [Parameter(Mandatory)] [string] $WorkshopRoot,
    [string] $ModRoot = (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Teardown/mods'),
    [ValidateSet('Voxel Plaza','Downtown','Fernway City','Oak Street','Semi-Realistic Destructible Houses','Acacia Apartments','The Soviet Yard','Crosswind Expressway','Riverside Quarter','Ironridge Correctional Center','Moonrise District','Sokol Village','Sosnowo Village','Siberian Village')] [string[]] $Map,
    [switch] $RefreshWorkshop
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Tag-LivingWorldBuildings.ps1')
$workshop = Get-Item -LiteralPath $WorkshopRoot
$destination = Get-Item -LiteralPath $ModRoot
$stageRoot = Join-Path $destination.Parent.FullName ('LivingWorld-city-install-' + [Guid]::NewGuid().ToString('N'))
$cities = @(
    @{ Id='2430961153'; Key='voxel'; Folder='thunder_buddies_voxel_plaza'; Name='Voxel Plaza'; Credit='o_O-r.'; Scene='level.xml' }
    @{ Id='3003605335'; Key='downtown'; Folder='thunder_buddies_downtown'; Name='Downtown'; Credit='Headcrab (servakus97)'; Scene='holovna.xml' }
    @{ Id='2414398387'; Key='fernway'; Folder='thunder_buddies_fernway_city'; Name='Fernway City'; Credit='Murdoc'; Scene='city.xml'; EntryIsScene=$true }
)
$optional = @(
    @{ Id='3309314451'; Key='oak'; Folder='thunder_buddies_living_oak_street'; Name='Oak Street'; Credit='Salad Fries'; Scene='2025.xml'; Preview='Script/menu-15.png' }
    @{ Id='3520589716'; Key='houses'; Folder='thunder_buddies_living_houses'; Name='Semi-Realistic Destructible Houses'; DisplayName="Grandma's House & Property One"; Credit='Turtlemoose, with electrical assets and scripts by Salad Fries and garage doors by YuLun'; Preview='Script/menu main.png' }
    @{ Id='2498343049'; Key='acacia'; Folder='thunder_buddies_acacia_apartments'; Name='Acacia Apartments'; Credit='David and Deffcolony'; Scene='map.xml'; Preview='teardown_preview.jpg' }
    @{ Id='3147816419'; Key='soviet'; Folder='thunder_buddies_soviet_yard'; Name='The Soviet Yard'; Credit='=HammeR='; Scene='main_MAP.xml' }
    @{ Id='2450686704'; Key='freeway'; Folder='thunder_buddies_crosswind_expressway'; Name='Crosswind Expressway'; Credit='GasMask'; Scene='crosswind_expressway.xml'; PreviousScene='freeway.xml'; EntryIsScene=$true
       Description='Thunder Buddies Studios Living World. Take roadside demolition jobs along a sprawling expressway, beside its cable-stayed crossing and service roads.' }
    @{ Id='2883159175'; Key='uzh'; Folder='thunder_buddies_riverside_quarter'; Name='Riverside Quarter'; Credit='headcrab (servakus97)'; Scene='riverside_quarter.xml'; PreviousScene='uzhmap.xml'; EntryIsScene=$true
       Description='Thunder Buddies Studios Living World. Quote apartment demolition in a riverside neighborhood of furnished blocks, tree-lined streets, and an island crossing.' }
    @{ Id='3047993521'; Key='ironridge'; Folder='thunder_buddies_ironridge'; Name='Ironridge Correctional Center'; Credit='PrismDL'; Scene='level.xml'; Preview='previews/preview.jpg'; StaticPreview=$true
       Description='Thunder Buddies Studios Living World. Decommission a maximum-security complex, from intake offices and the vehicle bay to two enclosed cell wings.' }
    @{ Id='3380825756'; Key='moonrise'; Folder='thunder_buddies_moonrise_district'; Name='Moonrise District'; Credit='-Sky_True_Vision_UA-'; Scene='BeforeLite.xml'; Preview='menu/sunny.png'; StaticPreview=$true
       Description='Thunder Buddies Studios Living World. Take demolition contracts around an intact coastal city with furnished apartments, office towers, a metro station, and waterfront cafes.' }
    @{ Id='2678285559'; Key='sokol'; Folder='thunder_buddies_sokol_village'; Name='Sokol Village'; Credit='Mr.Random and FoxyPlayzYT'; Preview='preview.png'; StaticPreview=$true
       Description='Thunder Buddies Studios Living World. Take work orders on a rural main street with nine homes, a gas station and a salvage yard. Includes seasonal layouts.' }
    @{ Id='3430923231'; Key='sosnowo'; Folder='thunder_buddies_sosnowo_village'; Name='Sosnowo Village'; Credit='Flaczek (Bronnek)'; Scene='sosnowo.xml'; EntryIsScene=$true; StaticPreview=$true
       Description='Thunder Buddies Studios Living World. Work the houses and roadside sites in a forest village with a river, a sawmill and a fire station.' }
    @{ Id='3487437237'; Key='siberian'; Folder='thunder_buddies_siberian_village'; Name='Siberian Village'; Credit='DimonB18'; Scene='siberian.xml'; EntryIsScene=$true; StaticPreview=$true
       Description='Thunder Buddies Studios Living World. Visit a snowy 1970s settlement and take jobs at a cottage, shop, garage, bathhouse or village school.' }
)
$cities += @($optional | Where-Object {
    $_.Name -in $Map -or (Test-Path -LiteralPath (Join-Path $workshop.FullName "$($_.Id)/info.txt"))
})
if ($Map) { $cities = @($cities | Where-Object { $_.Name -in $Map }) }

function Get-Scene($Path) {
    $xml = [System.Xml.XmlDocument]::new()
    $xml.PreserveWhitespace = $true
    $xml.Load($Path)
    return $xml
}

function Add-ContractTag($Element, $Tag, $Position) {
    if (-not $Element) { throw "Required original property component $Tag was not found." }
    $tags = @($Element.GetAttribute('tags') -split '\s+' | Where-Object { $_ -and ($_ -split '=')[0] -ne $Tag })
    $Element.SetAttribute('tags', (($tags + "$Tag=$Position") -join ' '))
}

function Remove-EntityTag($Element, $Tag) {
    if (-not $Element) { return }
    $tags = @($Element.GetAttribute('tags') -split '\s+' | Where-Object { $_ -and ($_ -split '=')[0] -ne $Tag })
    if ($tags.Count) { $Element.SetAttribute('tags', ($tags -join ' ')) }
    else { $Element.RemoveAttribute('tags') }
}

function Save-Scene($Xml, $Path) {
    $Xml.Save($Path)
    $null = Get-Scene $Path
}

$launcherRoot = Join-Path $PSScriptRoot 'launcher'
. (Join-Path $launcherRoot 'Install-OakStreetLife.ps1')
. (Join-Path $launcherRoot 'Install-LivingWorldPreviews.ps1')
. (Join-Path $launcherRoot 'Install-IronridgeSigns.ps1')
$logo = Join-Path $PSScriptRoot '../mod/gfx/thunder-buddies.png'
if (!(Test-Path -LiteralPath $logo)) {
    $logo = Join-Path $PSScriptRoot '../thunder_buddies_living_world/gfx/thunder-buddies.png'
}

function Install-Launcher($Folder, $City) {
    Copy-Item -LiteralPath (Join-Path $launcherRoot 'living_world_launch.lua') -Destination $Folder -Force
    Copy-Item -LiteralPath (Join-Path $launcherRoot 'living_world_shade.png') -Destination $Folder -Force
    Copy-Item -LiteralPath (Join-Path $launcherRoot 'map-setup.lua') -Destination (Join-Path $Folder 'living_world_launcher_data.lua') -Force
    Copy-Item -LiteralPath $logo -Destination (Join-Path $Folder 'living_world_studio.png') -Force
    $scene = Get-Scene (Join-Path $launcherRoot 'main.xml')
    $script = $scene.SelectSingleNode('/scene/script')
    $script.SetAttribute('param0',"map=$($City.Key)")
    $preview = Join-Path $Folder $(if ($City.Preview) { $City.Preview } else { 'preview.jpg' })
    if (Test-Path -LiteralPath $preview -PathType Leaf) {
        $bytes = [IO.File]::ReadAllBytes($preview)
        $extension = if ($bytes.Length -gt 4 -and $bytes[0] -eq 137 -and $bytes[1] -eq 80) { 'png' } else { 'jpg' }
        $asset = "living_world_map_preview.$extension"
        Copy-Item -LiteralPath $preview -Destination (Join-Path $Folder $asset) -Force
        $script.SetAttribute('param1',"preview=MOD/$asset")
    }
    if (!$City.StaticPreview) { Add-LivingWorldPreview $scene $Folder $City }
    Save-Scene $scene (Join-Path $Folder 'main.xml')
}

foreach ($city in $cities) {
    $source = Join-Path $workshop.FullName $city.Id
    if (-not (Test-Path -LiteralPath (Join-Path $source 'info.txt') -PathType Leaf)) {
        throw "Steam Workshop item $($city.Id) is not installed under $($workshop.FullName)."
    }
}

[void](New-Item -ItemType Directory -Path $stageRoot)
foreach ($city in $cities) {
    $source = Join-Path $workshop.FullName $city.Id
    $installed = Join-Path $destination.FullName $city.Folder
    $stage = Join-Path $stageRoot $city.Folder
    $origin = if (!$RefreshWorkshop -and (Test-Path -LiteralPath $installed)) { $installed } else { $source }
    [void](New-Item -ItemType Directory -Path $stage)
    Get-ChildItem -LiteralPath $origin -Force | Where-Object Name -notin 'id.txt','living-world-preview' |
        ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $stage -Recurse -Force }
    $entry = Join-Path $stage 'main.xml'
    if ($city.Scene) { $scene = Join-Path $stage $city.Scene }
    if (-not (Test-Path -LiteralPath (Join-Path $stage 'living-world-city.txt'))) {
        if ($city.EntryIsScene) {
            Move-Item -LiteralPath $entry -Destination $scene
        } elseif (-not (Test-Path -LiteralPath (Join-Path $stage 'voxel-plaza-menu.xml'))) {
            Move-Item -LiteralPath $entry -Destination (Join-Path $stage 'original-map-menu.xml')
        }
    } else {
        if ($city.Key -in 'oak','houses' -and -not (Test-Path -LiteralPath (Join-Path $stage 'original-map-menu.xml'))) {
            Copy-Item -LiteralPath $entry -Destination (Join-Path $stage 'original-map-menu.xml')
        }
        if ($city.PreviousScene -and !(Test-Path -LiteralPath $scene -PathType Leaf)) {
            Move-Item -LiteralPath (Join-Path $stage $city.PreviousScene) -Destination $scene
        }
    }
    switch ($city.Id) {
        '2430961153' {
            $xml = Get-Scene $scene
            $legacy = $xml.SelectSingleNode('//script[@file="MOD/script/keymap.lua" or @file="MOD/living_world_map_settings.lua" or @file="MOD/script/living-world-keymap.lua"]')
            if (-not $legacy) { throw 'Voxel Plaza original map controls could not be located.' }
            $legacy.SetAttribute('file','MOD/script/living-world-keymap.lua')
            $keymap = Join-Path $stage 'script/keymap.lua'
            $adapter = Join-Path $stage 'script/living-world-keymap.lua'
            & (Join-Path $PSScriptRoot 'local-voxel-plaza/Install-LegacyControls.ps1') -Source $keymap -Destination $adapter
            $positions=@(2,5,8)
            $towers=$xml.SelectNodes('/scene/group[@layer="buildFree"]/vox[@file="MOD/main/Building 2.vox"]')
            if ($towers.Count -ne $positions.Count) { throw 'Expected exactly three Voxel Plaza towers.' }
            for ($i=0; $i -lt $positions.Count; $i++) {
                $doors = $towers[$i].SelectNodes('./voxbox[@size="14 32 1"]')
                if ($doors.Count -lt 2) { throw 'Voxel Plaza entrance doors were not found.' }
                Add-ContractTag $doors[0] 'lw_contract_target' $positions[$i]
                Add-ContractTag $doors[1] 'lw_contract_target' $positions[$i]
                Remove-EntityTag $towers[$i] 'lw_contract_protected'
            }
            $lots=Add-LivingWorldCityBuildings $xml 'v'
            Add-LivingWorldVoxelInteriors $xml
            Write-Host "Voxel Plaza has $lots building lots."
            Save-Scene $xml $scene
        }
        '3003605335' {
            # Downtown contains legacy attributes that Teardown accepts but a standard XML reader rejects.
            $level = [IO.File]::ReadAllText($scene)
            $depots=@(
                @{ Point='-25.5 5.4 96.49998'; Position=1; File='living-world-loading-bay' }
                @{ Point='130.0 0.4 -126.8'; Position=4; File='living-world-rail-yard' }
                @{ Point='107.1 0.4 -43.6'; Position=7; File='living-world-service-warehouse' }
            )
            foreach ($depot in $depots) {
                $point=[regex]::Escape($depot.Point)
                $bayInstance = '(<instance\s+pos="' + $point + '"[^>]*file="MOD/prefabs/buildings/sklad/)(?:lw-lot-d[0-9a-f]{10}-)?(sklad1|' + $depot.File + ')(\.xml")'
                if ([regex]::Matches($level,$bayInstance).Count -ne 1) { throw "Downtown depot $($depot.Position) was not found uniquely." }
                $level=[regex]::Replace($level,$bayInstance,('${1}' + $depot.File + '${3}'))
                $prefab = Join-Path $stage "prefabs/buildings/sklad/$($depot.File).xml"
                $prefabSource = if (Test-Path -LiteralPath $prefab) { $prefab } else { Join-Path $stage 'prefabs/buildings/sklad/sklad1.xml' }
                $bay = Get-Scene $prefabSource
                Add-ContractTag ($bay.SelectSingleNode('//vox[@object="dverka_livo"]')) 'lw_contract_target' $depot.Position
                Add-ContractTag ($bay.SelectSingleNode('//vox[@object="dverka_pravo"]')) 'lw_contract_target' $depot.Position
                Remove-EntityTag ($bay.SelectSingleNode('//vox[@object="stina_garash"]')) 'lw_contract_protected'
                Save-Scene $bay $prefab
            }
            $level=Add-LivingWorldDowntownBuildings $level $stage
            [IO.File]::WriteAllText($scene,$level)
            $litePath = Join-Path $stage 'holovnaLITE.xml'
            $lite = [IO.File]::ReadAllText($litePath)
            foreach ($depot in $depots) {
                $point=[regex]::Escape($depot.Point)
                $bayInstance = '(<instance\s+pos="' + $point + '"[^>]*file="MOD/prefabs/buildings/sklad/)(?:lw-lot-d[0-9a-f]{10}-)?(sklad1|' + $depot.File + ')(\.xml")'
                if ([regex]::Matches($lite,$bayInstance).Count -ne 1) { throw "Downtown Lite depot $($depot.Position) was not found uniquely." }
                $lite=[regex]::Replace($lite,$bayInstance,('${1}' + $depot.File + '${3}'))
            }
            $lite = Add-LivingWorldDowntownBuildings $lite $stage
            $fullLots = @(Get-LivingWorldDowntownLotIds $level)
            $liteLots = @(Get-LivingWorldDowntownLotIds $lite)
            if (($fullLots -join ',') -ne ($liteLots -join ',')) { throw 'Downtown Full and Lite property placements differ.' }
            [IO.File]::WriteAllText($litePath,$lite)
        }
        '2414398387' {
            $xml = Get-Scene $scene
            $positions=@(3,6,9)
            $awnings=$xml.SelectNodes('//group[@name="stores"]/group/vox[@object="storeFront"]/vox[@object="awning"]')
            if ($awnings.Count -ne $positions.Count) { throw 'Expected three Fernway storefront awnings.' }
            for ($i=0; $i -lt $positions.Count; $i++) {
                Add-ContractTag $awnings[$i] 'lw_contract_target' $positions[$i]
                Remove-EntityTag $awnings[$i].ParentNode 'lw_contract_protected'
            }
            foreach ($roof in $xml.SelectNodes('//vox[@file="MOD/main/vox/building_tall_glass_top.vox" and @object="ball"]')) {
                Remove-EntityTag $roof 'unbreakable'
            }
            $config = $xml.SelectSingleNode('//script[@file="MOD/main/script/mapConfig.lua"]')
            if ($config) {
                $config.SetAttribute('param1','debug:unbreakable_shapes=false')
                $config.SetAttribute('param2','debug:godMode=false')
            }
            $lots=Add-LivingWorldCityBuildings $xml 'f'
            Add-LivingWorldFernwayPresets $xml
            Write-Host "Fernway City has $lots building lots."
            Save-Scene $xml $scene
        }
        '3309314451' {
            $xml = Get-Scene $scene
            $lots = Add-LivingWorldOakStreetBuildings $xml
            Add-LivingWorldOakStreetLife $xml $stage $launcherRoot
            Save-Scene $xml $scene
            Write-Host "Oak Street has $lots properties. Furnished houses and interior wiring default to on."
        }
        '3520589716' {
            foreach ($variant in 'semistatic.xml','dynamic.xml') {
                $variantPath = Join-Path $stage $variant
                $xml = Get-Scene $variantPath
                Add-LivingWorldDetailedHouses $xml
                Save-Scene $xml $variantPath
            }
            Write-Host 'Semi-Realistic Destructible Houses has two properties in both physics modes.'
        }
        '2498343049' {
            $xml = Get-Scene $scene
            if (Test-Path -LiteralPath (Join-Path $stage 'elevator/misc.vox') -PathType Leaf) {
                foreach ($motor in $xml.SelectNodes("//vox[@file='MOD/vox/elevator/misc.vox']")) {
                    $motor.SetAttribute('file','MOD/elevator/misc.vox')
                }
            }
            Add-LivingWorldAcaciaTowers $xml $stage
            Save-Scene $xml $scene
            Write-Host 'Acacia Apartments has three tower contracts and per-tower furnishings.'
        }
        '3147816419' {
            foreach ($variant in 'main_MAP.xml','main_LITE.xml') {
                $variantPath = Join-Path $stage $variant
                $xml = Get-Scene $variantPath
                Add-LivingWorldSovietYardBuildings $xml
                Save-Scene $xml $variantPath
            }
            Write-Host 'The Soviet Yard has two apartment block contracts in Full and Lite.'
        }
        '2450686704' {
            $xml = Get-Scene $scene
            # Renaming main.xml changes the engine's LEVEL asset root.
            foreach ($file in $xml.SelectNodes('//@file[starts-with(.,"LEVEL/")]')) {
                $file.Value = 'MOD/main/' + $file.Value.Substring(6)
            }
            Add-LivingWorldFreewaySites $xml
            Add-LivingWorldClearDay $xml
            Save-Scene $xml $scene
            Write-Host 'Crosswind Expressway has four roadside contracts.'
        }
        '2883159175' {
            $xml = Get-Scene $scene
            Add-LivingWorldUzhBuildings $xml
            Add-LivingWorldClearDay $xml
            Save-Scene $xml $scene
            Write-Host 'Riverside Quarter has six apartment contracts.'
        }
        '3047993521' {
            $xml = Get-Scene $scene
            Add-LivingWorldIronridgeSites $xml
            Repair-LivingWorldIronridgeScene $xml $stage
            Install-LivingWorldIronridgeSigns $xml $stage
            Install-LivingWorldIronridgeTools $xml $stage $launcherRoot
            Save-Scene $xml $scene
            Write-Host 'Ironridge Correctional Center has four structural contracts.'
        }
        '3380825756' {
            foreach ($variant in 'BeforeLite.xml','Before.xml') {
                $variantPath = Join-Path $stage $variant
                $xml = Get-Scene $variantPath
                Add-LivingWorldMoonriseSites $xml
                Set-LivingWorldMoonriseEntry $xml
                Save-Scene $xml $variantPath
            }
            Repair-LivingWorldMoonriseAudio $stage
            Write-Host 'Moonrise District has four construction sites in both sandbox layouts.'
        }
        '2678285559' {
            foreach ($variant in 'sandbox','christmas','halloween') {
                $variantPath = Join-Path $stage "map/$variant.xml"
                $xml = Get-Scene $variantPath
                Add-LivingWorldSokolSites $xml
                Save-Scene $xml $variantPath
            }
            $cleaner = Join-Path $stage 'main/scripts/Cleaner.lua'
            $scriptText = [IO.File]::ReadAllText($cleaner).Replace('function script.tick()', 'function server.tick()')
            [IO.File]::WriteAllText($cleaner, $scriptText)
            Write-Host 'Sokol Village has eleven work orders across its three career layouts.'
        }
        '3430923231' {
            $xml = Get-Scene $scene
            Convert-LivingWorldMainAssetPaths $xml $stage
            Add-LivingWorldSosnowoSites $xml $stage
            Add-LivingWorldClearDay $xml
            Save-Scene $xml $scene
            Write-Host 'Sosnowo Village has thirteen work orders.'
        }
        '3487437237' {
            $xml = Get-Scene $scene
            Convert-LivingWorldMainAssetPaths $xml $stage
            Add-LivingWorldSiberianSites $xml
            Add-LivingWorldClearDay $xml
            $day = $xml.SelectSingleNode('/scene/environment[@layer="lw_clear_day"]')
            $day.SetAttribute('snowamount','0.5')
            $day.SetAttribute('snowonground','true')
            Save-Scene $xml $scene
            Write-Host 'Siberian Village has five work orders.'
        }
    }
    $options = Join-Path $stage 'options.lua'
    if (Test-Path -LiteralPath $options) {
        Move-Item -LiteralPath $options -Destination (Join-Path $stage 'original-map-options.lua')
    }
    Install-Launcher $stage $city
    $displayName = if ($city.DisplayName) { $city.DisplayName } else { $city.Name }
    $description = $city.Description
    if ($description) {
        @"
Living World edition by Thunder Buddies Studios
Original map by $($city.Credit)
https://steamcommunity.com/sharedfiles/filedetails/?id=$($city.Id)
"@ | Set-Content -LiteralPath (Join-Path $stage 'MAP-SOURCE.txt') -Encoding utf8
    } else {
        $description = "Thunder Buddies single-player city edition. Open F6 for contracts, settings, and Survey Camera. Original map by $($city.Credit)"
    }
    @"
name = Thunder Buddies: Living World - $displayName
author = Thunder Buddies Studios
description = $description
tags = map
"@ | Set-Content -LiteralPath (Join-Path $stage 'info.txt') -Encoding utf8
    $city.Id | Set-Content -LiteralPath (Join-Path $stage 'living-world-city.txt') -Encoding utf8
}

foreach ($city in $cities) {
    $installed = Join-Path $destination.FullName $city.Folder
    $stage = Join-Path $stageRoot $city.Folder
    $backup = Join-Path $stageRoot ($city.Folder + '.backup')
    $replaced = Test-Path -LiteralPath $installed
    if ($replaced) { Move-Item -LiteralPath $installed -Destination $backup }
    try {
        Move-Item -LiteralPath $stage -Destination $installed
    } catch {
        if ($replaced) { Move-Item -LiteralPath $backup -Destination $installed }
        throw
    }
    Write-Output $installed
}
Write-Output "Backups and setup results are in $stageRoot"
