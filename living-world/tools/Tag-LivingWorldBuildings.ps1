function Get-LivingWorldBuildingId($City, $Location) {
    $hasher = [Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [Text.Encoding]::UTF8.GetBytes($Location)
        return $City + ([BitConverter]::ToString($hasher.ComputeHash($bytes)).Replace('-','').ToLowerInvariant()).Substring(0,10)
    } finally { $hasher.Dispose() }
}

function Add-LivingWorldBuilding($Root, $Id, $Number) {
    $shapes = $Root.SelectNodes('descendant-or-self::*[(self::vox or self::voxbox) and not(@collide="false") and not(ancestor::vehicle)]')
    if (-not $shapes.Count) { throw "Building $Id has no eligible geometry." }
    foreach ($shape in $shapes) {
        Add-ContractTag $shape 'lw_building' $Id
        Add-ContractTag $shape 'lw_building_number' $Number
    }
}

function Add-LivingWorldVillageContract($Root, $Selector, $Prefix, $Number) {
    $shapes = @($Root.SelectNodes($Selector) | Where-Object {
        $_.GetAttribute('collide') -ne 'false' -and $_.GetAttribute('tags') -notmatch '(?:^|\s)unbreakable(?:=\S+)?(?:\s|$)'
    })
    if (!$shapes.Count) { throw "No breakable geometry found for $Prefix worksite $Number." }
    $id = '{0}{1:x10}' -f $Prefix, $Number
    foreach ($shape in $shapes) {
        Add-ContractTag $shape 'lw_building' $id
        Add-ContractTag $shape 'lw_building_number' $Number
    }
}

function Add-LivingWorldSokolSites($Xml) {
    foreach ($number in 1..9) {
        $house = $Xml.SelectSingleNode("/scene/group[@name='Buidlings']/group[@name='House$number']")
        if (!$house) { throw "Sokol House$number was not found." }
        Add-LivingWorldVillageContract $house './group[starts-with(@name,"House")]//vox[not(ancestor::vehicle) and not(@prop="true")] | ./group[starts-with(@name,"House")]//voxbox[not(ancestor::vehicle) and not(@prop="true")]' 'k' $number
    }
    Add-LivingWorldVillageContract $Xml '/scene/group[@name="Gas Station"]//voxbox[contains(@brush,"/station2.vox") and (@object="walle" or starts-with(@object,"roof"))]' 'k' 10
    Add-LivingWorldVillageContract $Xml '/scene/group[@name="Junkyard"]/vox[contains(@file,"/shed.vox")]' 'k' 11
}

function Convert-LivingWorldMainAssetPaths($Xml, $Folder) {
    # The replacement launcher occupies main.xml. Keep the gameplay scene's old asset root.
    foreach ($asset in $Xml.SelectNodes('//@*[starts-with(.,"LEVEL/")]')) {
        $path = 'main/' + $asset.Value.Substring(6)
        if (!(Test-Path -LiteralPath (Join-Path $Folder $path) -PathType Leaf)) {
            throw "The original level asset $path is missing."
        }
        $asset.Value = "MOD/$path"
    }
}

function Add-LivingWorldSosnowoSites($Xml, $Folder) {
    $houses = @(
        @{ File='prefabs/red_house.xml'; Position='4.8 -2.6 -51.5' }
        @{ File='prefabs/red_house.xml'; Position='4.8 -2.6 -30.7' }
        @{ File='prefabs/red_house.xml'; Position='4.8 -2.6 -10.3' }
        @{ File='prefabs/red_house.xml'; Position='9.4 -2.6 -15.1' }
        @{ File='prefabs/red_house.xml'; Position='9.4 -2.6 -35.90003' }
        @{ File='prefabs/red_house.xml'; Position='9.4 -2.6 5.30003' }
        @{ File='vox/Log_House_prefab.xml'; Position='-10.0 0.6 30.4' }
    )
    for ($i = 0; $i -lt $houses.Count; $i++) {
        $house = $houses[$i]
        $number = $i + 1
        $file = "lw-sosnowo-house-$number.xml"
        $placement = $Xml.SelectNodes("/scene/group[@name='BUDYNKI']/instance[@pos='$($house.Position)' and (@file='MOD/$($house.File)' or @file='MOD/$file')]")
        if ($placement.Count -ne 1) { throw "Sosnowo house $number was not found uniquely." }
        $prefab = Get-Scene (Join-Path $Folder $house.File)
        $selector = if ($number -eq 7) { '//body[@name="Log House"]/group[@name="Walls"]//voxbox' }
            else { '//vox[@file="MOD/models/complete_hause.vox"]' }
        Add-LivingWorldVillageContract $prefab $selector 'p' $number
        Save-Scene $prefab (Join-Path $Folder $file)
        $placement[0].SetAttribute('file', "MOD/$file")
    }
    $files = @('house1.vox','house11.vox','house3.vox','house12.vox','house4.vox')
    for ($i = 0; $i -lt $files.Count; $i++) {
        Add-LivingWorldVillageContract $Xml "/scene/vox[@file='MOD/vox/$($files[$i])']" 'p' ($i + 8)
    }
    Add-LivingWorldVillageContract $Xml '/scene/vox[@file="MOD/stationroof.vox"]' 'p' 13
}

function Add-LivingWorldSiberianSites($Xml) {
    Add-LivingWorldVillageContract $Xml '/scene/group[@name="izba 1"]/vox[@object="dom"]' 'b' 1
    Add-LivingWorldVillageContract $Xml '/scene/group[@name="magaz"]/vox[@object="magaz"]' 'b' 2
    Add-LivingWorldVillageContract $Xml '/scene/group[@name="garaj"]/vox[@object="garaj"]' 'b' 3
    Add-LivingWorldVillageContract $Xml '/scene/group[@name="instance=MOD/banya.xml"]/vox[@object="banea"]' 'b' 4
    Add-LivingWorldVillageContract $Xml '/scene/vox[@file="MOD/main/shkola.vox" and starts-with(@object,"shkola ")]' 'b' 5
}

function Add-LivingWorldMoonriseSites($Xml) {
    $sites = @(
        @{ Group='metro stat'; Number=1; Metro=$true },
        @{ Group='cafes'; Number=2 },
        @{ Group='office1'; Number=3 },
        @{ Group='office2'; Number=4 }
    )
    foreach ($site in $sites) {
        $groups = $Xml.SelectNodes("/scene/group[@name='$($site.Group)']")
        if ($groups.Count -ne 1) { throw "Moonrise site $($site.Group) was not found uniquely." }
        $shapes = $groups[0].SelectNodes('./voxbox[not(@collide="false") and not(@prop="true") and not(contains(concat(" ",normalize-space(@tags)," ")," unbreakable "))]')
        if ($site.Metro) {
            $shapes = @($shapes | Where-Object {
                $_.GetAttribute('object') -in 'Concrete','window-glass','shape_5' -and
                [double](($_.GetAttribute('pos') -split ' ')[1]) -ge 0
            })
        }
        if ($shapes.Count -lt 8) { throw "Moonrise site $($site.Group) has too few structural parts." }
        $id = 'm{0:x10}' -f $site.Number
        foreach ($shape in $shapes) {
            Add-ContractTag $shape 'lw_building' $id
            Add-ContractTag $shape 'lw_building_number' $site.Number
        }
    }
}

function Set-LivingWorldMoonriseEntry($Xml) {
    # The original cleanup script uses the camera from the server script context.
    foreach ($legacy in @($Xml.SelectNodes('/scene/script[@file="debriscleanup.lua" or @file="MOD/scripts/back_to_menu.lua"]'))) {
        [void]$legacy.ParentNode.RemoveChild($legacy)
    }
    foreach ($sign in $Xml.SelectNodes('//*[@desc and starts-with(@desc,"Thank you for downloading the map!")]')) {
        $sign.RemoveAttribute('desc')
    }
    foreach ($oldSpawn in @($Xml.SelectNodes('//spawnpoint[@name="Game Spawnpoint"]'))) {
        [void]$oldSpawn.ParentNode.RemoveChild($oldSpawn)
    }
    $spawn = $Xml.CreateElement('spawnpoint')
    $spawn.SetAttribute('name','Moonrise worksite')
    $spawn.SetAttribute('pos','-27.5 16.2 -29.4')
    $spawn.SetAttribute('rot','0 90 0')
    [void]$Xml.DocumentElement.PrependChild($spawn)
}

function Repair-LivingWorldMoonriseAudio($Folder) {
    $scripts = @{
        'Asounds/light-switch.lua' = @{ 'MOD/snd/click.ogg' = 'clickup.ogg' }
        'a_font1.lua' = @{ 'MOD/main/snd/fan.ogg' = 'light/machine_vent0.ogg' }
        'forcefield2.lua' = @{ 'MOD/main/snd/fan.ogg' = 'light/machine_vent0.ogg' }
        'scripts/elevator.lua' = @{
            'MOD/elevator/hydraulic-loop-stuck.ogg' = 'vehicle/hydraulic-loop.ogg'
            'MOD/elevator/elevator_stop.ogg' = 'elevator-chime.ogg'
            'MOD/elevator/elevator_start.ogg' = 'clickup.ogg'
            'MOD/elevator/spark-0.ogg' = 'spark0.ogg'
        }
        'prefab/vehicles/tanuki.xml' = @{ 'MOD/snd/vehicles/tanuki/tanuki' = 'pickup' }
    }
    foreach ($script in Get-ChildItem -LiteralPath (Join-Path $Folder 'AR SIGN') -Filter '*.lua' -File) {
        $scripts["AR SIGN/$($script.Name)"] = @{ 'MOD/snd/electric1-drive.ogg' = 'vehicle/electric1-drive.ogg' }
    }
    foreach ($entry in $scripts.GetEnumerator()) {
        $path = Join-Path $Folder $entry.Key
        $source = [IO.File]::ReadAllText($path)
        $fixed = $source
        foreach ($replacement in $entry.Value.GetEnumerator()) {
            if (!(Test-Path -LiteralPath (Join-Path $Folder $replacement.Key.Substring(4)))) {
                $fixed = $fixed.Replace($replacement.Key,$replacement.Value)
            }
        }
        if ($fixed -ne $source) { [IO.File]::WriteAllText($path,$fixed) }
    }
}

function Add-LivingWorldOakStreetBuildings($Xml) {
    $addresses=@(15,16,17,18,20,22,24,25,26,27,28)
    foreach ($address in ($addresses + 0)) {
        $name = if ($address) { [string]$address } else { 'Gas Station' }
        $path = if ($address) { "/scene/script/script/group[@name='$name']" } else { "/scene/script/group[@name='$name']" }
        $root = $Xml.SelectSingleNode($path)
        if (-not $root) { throw "Oak Street property $name could not be located." }
        $id = Get-LivingWorldBuildingId 'o' $name
        $structure = $root.SelectNodes('./group[not(@name="Site" or @name="Systems" or @name="Furniture" or @name="Unfurnished" or starts-with(@name,"Quest"))] | ./vox | ./voxbox')
        foreach ($part in $structure) {
            if ($part.SelectSingleNode('descendant-or-self::*[(self::vox or self::voxbox) and not(@collide="false") and not(ancestor::vehicle)]')) {
                Add-LivingWorldBuilding $part $id $address
            }
        }
        if (-not $root.SelectSingleNode(".//*[contains(@tags,'lw_building=$id')]")) {
            throw "Oak Street property $name has no structural shapes."
        }
    }
    return ($addresses.Count + 1)
}

function Add-LivingWorldDetailedHouses($Xml) {
    $lots = @(
        @{ Key='house1'; Number=1; Groups=@('basement','1st floor','siding','roof','garage','awning') }
        @{ Key='grams'; Number=2; Groups=@('basement','garage','first','rafter','second','roof','SIDING','frames') }
    )
    foreach ($lot in $lots) {
        $root = $Xml.SelectSingleNode("/scene/group[@layer='$($lot.Key)']")
        if (!$root) { throw "House layer $($lot.Key) could not be located." }
        $id = Get-LivingWorldBuildingId 's' $lot.Key
        foreach ($group in $lot.Groups) {
            $part = $root.SelectSingleNode("./group[@name='$group']")
            if (!$part) { throw "House layer $($lot.Key) is missing its $group group." }
            Add-LivingWorldBuilding $part $id $lot.Number
        }
    }
}

function Add-LivingWorldAcaciaPrefab($Instance, $Folder, $Id, $Number, $Copies) {
    $file = $Instance.GetAttribute('file')
    if ($file -notmatch '^MOD/prefab/(.+\.xml)$' -or $file -match '/furniture\d+\.xml$') { return }
    $relative = $Matches[1]
    if ($relative.StartsWith("lw-$Id-")) { return }
    if (!$Copies.ContainsKey($relative)) {
        $generated = "lw-$Id-" + $relative.Replace('/','-')
        $Copies[$relative] = $generated
        $prefab = Get-Scene (Join-Path $Folder "prefab/$relative")
        if ($prefab.SelectSingleNode('//vox|//voxbox')) {
            Add-LivingWorldBuilding $prefab.DocumentElement $Id $Number
        }
        foreach ($child in $prefab.SelectNodes('//instance')) {
            Add-LivingWorldAcaciaPrefab $child $Folder $Id $Number $Copies
        }
        Save-Scene $prefab (Join-Path $Folder "prefab/$generated")
    }
    $Instance.SetAttribute('file',"MOD/prefab/$($Copies[$relative])")
}

function Add-LivingWorldAcaciaTowers($Xml, $Folder) {
    $number = 0
    foreach ($name in 'Tower Wood','Tower Cladding','Tower Brick') {
        $number++
        $tower = $Xml.SelectSingleNode("/scene/group[@name='Scene']/group[@name='$name']")
        if (!$tower) { throw "Acacia structure $name could not be located." }
        $id = Get-LivingWorldBuildingId 'a' $name
        foreach ($root in $tower.SelectNodes('./group[@name="roof"]|./group[@name="floors"]/script/group[@name="ground floor"]')) {
            Add-LivingWorldBuilding $root $id $number
        }
        $copies = @{}
        foreach ($instance in $tower.SelectNodes('./group[@name="stairwell"]//instance|./group[@name="floors"]/script/instance')) {
            Add-LivingWorldAcaciaPrefab $instance $Folder $id $number $copies
        }
    }
}

function Add-LivingWorldSovietYardBuildings($Xml) {
    $number = 0
    foreach ($layer in 'KHRUSHEVKA','KHRUSHEVKA_EMPTY') {
        $number++
        $block = $Xml.SelectSingleNode("/scene/script/group[@layer='$layer']")
        if (!$block) { throw "Soviet Yard block $layer could not be located." }
        $id = Get-LivingWorldBuildingId 'y' $layer
        $structure = $block.SelectNodes('./group[@name="Roof"]|./group/group[@name="walls out" or @name="walls in" or @name="Floor" or @name="Stair"]')
        if (!$structure.Count) { throw "Soviet Yard block $layer has no structural groups." }
        foreach ($part in $structure) {
            if ($part.SelectSingleNode('.//vox|.//voxbox')) {
                Add-LivingWorldBuilding $part $id $number
            }
        }
    }
}

function Add-LivingWorldFreewaySites($Xml) {
    $sites = @(
        @{ Name='Toldo'; Point='-131.99997 3.3 110.89999'; Key='service-canopy' }
        @{ Name='Ponto Onibus'; Point='-33.7 1.4 108.4'; Key='riverside-shelter' }
        @{ Name='Ponto Onibus'; Point='193.00005 1.4 -105.0'; Key='east-shelter' }
        @{ Name='Ponto Onibus'; Point='-103.20001 1.4 -105.0'; Key='west-shelter' }
    )
    $number = 0
    foreach ($site in $sites) {
        $number++
        $groups = $Xml.SelectNodes("/scene/group[@name='$($site.Name)' and @pos='$($site.Point)']")
        if ($groups.Count -ne 1) { throw "Marginal Freeway site $($site.Key) was not found uniquely." }
        Add-LivingWorldBuilding $groups[0] (Get-LivingWorldBuildingId 'h' $site.Key) $number
    }
    $parking = $Xml.SelectNodes('/scene/group[@name="Cars"]')
    if ($parking.Count -ne 2) { throw 'Marginal Freeway vehicle groups were not found.' }
    foreach ($group in $parking) { $group.SetAttribute('layer','lw_freeway_vehicles') }
}

function Add-LivingWorldUzhBuildings($Xml) {
    $positions = @('49.3 5.0 17.0','63.3 5.0 11.6','30.6 5.0 17.0','-62.7 5.0 6.9','-44.0 5.0 7.6','-29.9 5.0 12.6')
    for ($i=0; $i -lt $positions.Count; $i++) {
        $point = $positions[$i]
        $buildings = $Xml.SelectNodes("/scene/group[@name='mapa-buildings']/vox[@pos='$point' and starts-with(@file,'MOD/map/prefabs/building')]")
        if ($buildings.Count -ne 1) { throw "UzhMap apartment at $point was not found uniquely." }
        Add-LivingWorldBuilding $buildings[0] (Get-LivingWorldBuildingId 'u' $point) ($i + 1)
    }
}

function Add-LivingWorldIronridgeSites($Xml) {
    $sites = @(
        @{ Name='Intake'; Point='-8.99999 30.30001 53.49999'; Key='intake'; Parts='./voxbox[@object="cinderblock"]' }
        @{ Name='Sally Port'; Point='-15.69999 30.40001 63.19999'; Key='vehicle-bay'; Parts='./group[@name="grp"]/voxbox[@object="concrete_slab_5_reinforced"]' }
        @{ Name='Cell Block'; Point='-47.0 30.50001 41.6'; Key='east-wing'; Parts='./group[@name="grp"]/voxbox[@object="concrete_slab_5_reinforced"]' }
        @{ Name='Cell Block'; Point='-75.7 30.50001 51.5'; Key='west-wing'; Parts='./group[@name="grp"]/voxbox[@object="concrete_slab_5_reinforced"]' }
    )
    $number = 0
    foreach ($site in $sites) {
        $number++
        $groups = $Xml.SelectNodes("/scene/group[@layer='building']//group[@name='$($site.Name)' and @pos='$($site.Point)']")
        if ($groups.Count -ne 1) { throw "Ironridge site $($site.Key) was not found uniquely." }
        $parts = $groups[0].SelectNodes($site.Parts)
        if (!$parts.Count) { throw "Ironridge site $($site.Key) is missing structural geometry." }
        $id = Get-LivingWorldBuildingId 'i' $site.Key
        foreach ($part in $parts) {
            if ($part.GetAttribute('tags') -match '(?:^|\s)unbreakable(?:\s|$)') {
                throw "Ironridge site $($site.Key) contains a protected work target."
            }
            Add-ContractTag $part 'lw_building' $id
            Add-ContractTag $part 'lw_building_number' $number
        }
    }
}

function Repair-LivingWorldIronridgeScene($Xml, $Folder) {
    foreach ($path in 'metal_door.xml','bathroom-door.xml','vox/lua/fire_door.lua') {
        if (Test-Path -LiteralPath (Join-Path $Folder $path) -PathType Leaf) { continue }
        $orphans = $Xml.SelectNodes("//instance[@file='MOD/$path'] | //script[@file='MOD/$path' and not(*)]")
        foreach ($orphan in $orphans) { [void]$orphan.ParentNode.RemoveChild($orphan) }
    }
    # The scanners have geometry and triggers but no script file in the Workshop scene.
    foreach ($wrapper in $Xml.SelectNodes('//script[not(@file) or @file=""]')) {
        $group = $Xml.CreateElement('group')
        foreach ($attribute in $wrapper.Attributes) {
            if ($attribute.Name -in 'name','pos','rot','layer','tags') { $group.SetAttribute($attribute.Name,$attribute.Value) }
        }
        while ($wrapper.FirstChild) { [void]$group.AppendChild($wrapper.FirstChild) }
        [void]$wrapper.ParentNode.ReplaceChild($group,$wrapper)
    }
}

function Install-LivingWorldIronridgeTools($Xml, $Folder, $LauncherRoot) {
    $sandbox = $Xml.SelectSingleNode('/scene/script[@file="sandbox.lua"]')
    if (!$sandbox) { throw 'Ironridge sandbox script could not be located.' }
    $sandbox.SetAttribute('param0','spawn=false')
    $sandbox.SetAttribute('param1','unlimited=false')

    $filename = 'living_world_ironridge_tools.lua'
    $policy = $Xml.SelectSingleNode("/scene/script[@file='MOD/$filename']")
    if (!$policy) {
        $policy = $Xml.CreateElement('script')
        $policy.SetAttribute('file',"MOD/$filename")
        [void]$Xml.DocumentElement.AppendChild($policy)
    }
    Copy-Item -LiteralPath (Join-Path $LauncherRoot $filename) -Destination $Folder -Force
}

function Add-LivingWorldClearDay($Xml) {
    $default = $Xml.SelectSingleNode('/scene/environment[not(@layer="lw_clear_day")]')
    if (!$default) { throw 'The original map environment was not found.' }
    $default.SetAttribute('layer','-lw_clear_day')
    $day = $Xml.SelectSingleNode('/scene/environment[@layer="lw_clear_day"]')
    if (!$day) {
        $day = $Xml.CreateElement('environment')
        $day.SetAttribute('layer','lw_clear_day')
        $day.SetAttribute('template','sunny')
        $day.SetAttribute('nightlight','false')
        [void]$Xml.DocumentElement.AppendChild($day)
    }
}

function Add-LivingWorldFernwayPresets($Xml) {
    $environment = $Xml.SelectSingleNode('/scene/group[@name="city"]/environment')
    if (!$environment) { throw 'Fernway City base environment could not be located.' }
    $looks = @(
        @{ Layer='lw_clear_day'; Nominal='sunny'; Sky='day.dds'; Night=$false; Wet=$false }
        @{ Layer='lw_clear_night'; Nominal='night'; Sky='night_clear.dds'; Night=$true; Wet=$false }
        @{ Layer='lw_rain_day'; Nominal='rain'; Sky='cloudy.dds'; Night=$false; Wet=$true }
        @{ Layer='lw_rain_night'; Nominal='rain'; Sky='cloudy.dds'; Night=$true; Wet=$true }
    )
    foreach ($look in $looks) {
        $old = $Xml.SelectSingleNode("/scene/group[@name='Living World weather' and @layer='$($look.Layer)']")
        if ($old) { [void]$old.ParentNode.RemoveChild($old) }
        $group = $Xml.CreateElement('group')
        $group.SetAttribute('name','Living World weather')
        $group.SetAttribute('layer',$look.Layer)
        $weather = $Xml.CreateElement('environment')
        $weather.SetAttribute('template',$look.Nominal)
        $weather.SetAttribute('skybox',$look.Sky)
        $weather.SetAttribute('skyboxbrightness',$(if ($look.Night) { '0.075' } else { '0.78' }))
        $weather.SetAttribute('sunBrightness',$(if ($look.Night) { '0.08' } elseif ($look.Wet) { '0.8' } else { '3.4' }))
        $weather.SetAttribute('ambient',$(if ($look.Night) { '0.4' } else { '1' }))
        $weather.SetAttribute('nightlight',"$($look.Night)".ToLowerInvariant())
        $weather.SetAttribute('rain',$(if ($look.Wet) { '0.55' } else { '0' }))
        $weather.SetAttribute('wetness',$(if ($look.Wet) { '0.57' } else { '0' }))
        $weather.SetAttribute('fogParams',$(if ($look.Wet) { '22 210 0.61 3' } else { '90 470 0.38 3' }))
        [void]$group.AppendChild($weather)
        [void]$Xml.DocumentElement.AppendChild($group)
    }
    $environment.SetAttribute('layer',(($looks | ForEach-Object { "-$($_.Layer)" }) -join ' '))
}

function Add-LivingWorldVoxelInteriors($Xml) {
    $exteriors = $Xml.SelectNodes('/scene/group[@layer="buildFree"]/vox[starts-with(@file,"MOD/main/Building ")]')
    $interiors = $Xml.SelectNodes('/scene/group[@layer="buildFree+"]/vox[starts-with(@file,"MOD/main/Building ")]')
    if ($exteriors.Count -ne $interiors.Count) { throw 'Voxel Plaza furnished lots do not match the exterior count.' }
    $invariant = [Globalization.CultureInfo]::InvariantCulture
    for ($i=0; $i -lt $exteriors.Count; $i++) {
        $outside, $inside = $exteriors[$i], $interiors[$i]
        $a, $b = ($outside.GetAttribute('pos') -split ' '), ($inside.GetAttribute('pos') -split ' ')
        if ($a.Count -ne 3 -or $b.Count -ne 3 -or $outside.GetAttribute('file') -ne $inside.GetAttribute('file')) {
            throw "Voxel Plaza lot $($i+1) has an unexpected furnished model."
        }
        for ($axis=0; $axis -lt 3; $axis++) {
            $delta = [double]::Parse($a[$axis],$invariant) - [double]::Parse($b[$axis],$invariant)
            if ([Math]::Abs($delta) -gt .02) { throw "Voxel Plaza lot $($i+1) has a different furnished position." }
        }
        $tags = $outside.GetAttribute('tags')
        $id = [regex]::Match($tags,'(?:^|\s)lw_building=(v[0-9a-f]{10})(?=\s|$)').Groups[1].Value
        if (-not $id) { throw "Voxel Plaza lot $($i+1) is missing its exterior ID." }
        Add-LivingWorldBuilding $inside $id ($i+1)
        $doorTag = $outside.SelectSingleNode('./voxbox[contains(@tags,"lw_contract_target=")]')
        if ($doorTag) {
            $target = [regex]::Match($doorTag.GetAttribute('tags'),'lw_contract_target=(\d+)').Groups[1].Value
            $doors = $inside.SelectNodes('./voxbox[@size="14 32 1"]')
            if ($doors.Count -lt 2) { throw "Voxel Plaza furnished lot $($i+1) has no matching entrance doors." }
            Add-ContractTag $doors[0] 'lw_contract_target' $target
            Add-ContractTag $doors[1] 'lw_contract_target' $target
        }
    }
}

function Add-LivingWorldCityBuildings($Xml, $City) {
    $roots = switch ($City) {
        'v' { $Xml.SelectNodes('/scene/group[@layer="buildFree"]/vox[starts-with(@file,"MOD/main/Building ")]') }
        'f' {
            $Xml.SelectNodes('/scene/group[@name="city"]/group[@name="gas station" or @name="clucks" or @name="tower" or @name="office"] |
                //group[@name="buildings" and @layer="-original"]/group[@name="skyscraper3"] |
                //group[@name="stores"]/group[@name="store1" or @name="store scene"]')
        }
    }
    $number=0
    $ids=@{}
    foreach ($root in $roots) {
        $position = $root.ParentNode.GetAttribute('name') + '/' + $root.GetAttribute('name') + '/' + $root.GetAttribute('pos')
        $id=Get-LivingWorldBuildingId $City $position
        if ($ids.ContainsKey($id)) { throw "Duplicate building position $position." }
        $ids[$id]=$true
        Add-LivingWorldBuilding $root $id (++$number)
    }
    if ($number -lt 20) { throw "Only $number building lots were found in city $City." }
    return $number
}

function Add-LivingWorldDowntownBuildings($Scene, $Folder) {
    $houses=[regex]::Match($Scene,'(?s)<group name="houses"[^>]*>.*?</group>')
    if (-not $houses.Success) { throw 'Downtown building instances could not be located.' }
    $pattern='<instance\s+pos="(?<position>[^"]+)"[^>]*file="MOD/(?<folder>prefabs/buildings(?:/[^"/]+)*)/(?<file>[^"/]+\.xml)"[^>]*/>'
    $matches=[regex]::Matches($houses.Value,$pattern)
    if ($matches.Count -lt 20) { throw "Only $($matches.Count) Downtown building lots were found." }
    $output=$houses.Value
    $ids=@{}
    for ($index=$matches.Count-1; $index -ge 0; $index--) {
        $match=$matches[$index]
        $file=$match.Groups['file'].Value -replace '^lw-lot-d[0-9a-f]{10}-',''
        $dir=$match.Groups['folder'].Value
        $id=Get-LivingWorldBuildingId 'd' $match.Groups['position'].Value
        if ($ids.ContainsKey($id)) { throw "Duplicate Downtown building position for $file." }
        $ids[$id]=$true
        $tagged="lw-lot-$id-$file"
        $xml=Get-Scene (Join-Path $Folder "$dir/$file")
        Add-LivingWorldBuilding $xml.DocumentElement $id ($index+1)
        Save-Scene $xml (Join-Path $Folder "$dir/$tagged")
        $name=$match.Groups['file']
        $output=$output.Remove($name.Index,$name.Length).Insert($name.Index,$tagged)
    }
    Write-Host "Downtown has $($matches.Count) building lots."
    return $Scene.Remove($houses.Index,$houses.Length).Insert($houses.Index,$output)
}

function Get-LivingWorldDowntownLotIds($Scene) {
    foreach ($match in [regex]::Matches($Scene,'lw-lot-(d[0-9a-f]{10})-')) {
        $match.Groups[1].Value
    }
}
