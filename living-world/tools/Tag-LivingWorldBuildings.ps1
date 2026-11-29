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
