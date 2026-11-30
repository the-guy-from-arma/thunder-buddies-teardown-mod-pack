$livingWorldPreviewLayers=@{
    oak='OutofBounds HolLite TRAlite UTLlite 15Finish 16Finish 17Finish 18Finish 20Finish 22Finish 24Finish 24Addition 25Finish 26Finish 27Finish 28Finish'
    houses='house1 grams'
    downtown='default summer'
    fernway=''
    voxel='buildFree street_props trees'
    acacia='tower-wood tower-cladding tower-brick'
    soviet='CARS FIRE GARAGES GAS HEAT KHRUSHEVKA KHRUSHEVKA_EMPTY STATION TRANSFORM VILLAGE WATER'
    freeway=''
    uzh=''
}

function Read-LivingWorldPreviewScene($Path) {
    $xml=[System.Xml.XmlDocument]::new()
    # Teardown accepts non-XML attribute names in some voxel generators.
    # Keep the map's terrain generators, which use ordinary XML parameters.
    $raw=[IO.File]::ReadAllText($Path)
    $raw=[regex]::Replace($raw,'<voxscript\b[^>]*(?:/>|>(?s:.*?)</voxscript>)',{
        param($match)
        if ($match.Value -match '^<voxscript\b[^>]*\bfile="MOD/(main/script/height\.lua|scripts/ground/ground\.lua|ground(_2)?\.lua|map/scripts/ground(yellow)?\.lua)"') {
            return $match.Value
        }
        return ''
    })
    $xml.LoadXml($raw)
    return $xml
}

function Copy-LivingWorldPreviewNode($Source, $Parent, $Context) {
    $kind=$Source.LocalName
    if ($kind -notin 'group','script','body','vox','voxbox','voxagon','vertex','environment','water','instance','voxscript' -and
        !($kind -eq 'compound' -and $Context.Map -eq 'freeway')) {return}
    $positive=$false
    $include=$false
    foreach ($layer in ($Source.GetAttribute('layer') -split '\s+')) {
        if (!$layer) {continue}
        if ($layer.StartsWith('-')) {
            if ($Context.Layers.Contains($layer.Substring(1))) {return}
        } else {
            $positive=$true
            if ($Context.Layers.Contains($layer)) {$include=$true}
        }
    }
    if ($positive -and !$include) {return}
    if ($kind -eq 'group' -and $Source.GetAttribute('name') -match '^(Systems|Furniture)$') {return}
    if ($kind -eq 'voxscript') {
        $generator=$Parent.OwnerDocument.ImportNode($Source,$true)
        $generator.RemoveAttribute('layer')
        [void]$Parent.AppendChild($generator)
        return
    }
    # Map scripts can contain transformed geometry. Keep the geometry with its local transform.
    $name=if ($kind -eq 'script') {'group'} else {$kind}
    $node=$Parent.OwnerDocument.CreateElement($name)
    foreach ($attr in $Source.Attributes) {
        if ($attr.Name -in 'layer','tags','prop','dynamic' -or
            ($kind -eq 'script' -and $attr.Name -notin 'name','pos','rot')) {continue}
        $node.SetAttribute($attr.Name,$attr.Value)
    }
    if ($kind -eq 'instance') {
        $file=$Source.GetAttribute('file')
        if ($file -notmatch '^MOD/(.+\.xml)$' -or $Context.Map -eq 'oak') {return}
        $path=[IO.Path]::GetFullPath((Join-Path $Context.Folder $Matches[1]))
        if (!$path.StartsWith($Context.Folder+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase) -or
            !(Test-Path -LiteralPath $path -PathType Leaf)) {return}
        if (!$Context.Prefabs.ContainsKey($path)) {
            # Cache before descending so malformed recursive instances cannot recurse indefinitely.
            $Context.Prefabs[$path]=''
            $original=Read-LivingWorldPreviewScene $path
            $prefab=[System.Xml.XmlDocument]::new()
            [void]$prefab.AppendChild($prefab.CreateElement('prefab'))
            foreach ($child in $original.DocumentElement.ChildNodes) {
                if ($child.NodeType -eq 'Element') {Copy-LivingWorldPreviewNode $child $prefab.DocumentElement $Context}
            }
            if ($prefab.DocumentElement.HasChildNodes) {
                $fileName='living-world-preview/{0}.xml' -f $Context.NextPrefab
                $Context.NextPrefab++
                $prefab.Save((Join-Path $Context.Folder $fileName))
                $Context.Prefabs[$path]="MOD/$fileName"
            }
        }
        $file=$Context.Prefabs[$path]
        if (!$file) {return}
        $node.SetAttribute('file',$file)
    }
    if ($kind -eq 'body') {$node.SetAttribute('dynamic','false')}
    foreach ($child in $Source.ChildNodes) {
        if ($child.NodeType -eq 'Element') {Copy-LivingWorldPreviewNode $child $node $Context}
    }
    if ($name -notin 'group','body' -or $node.HasChildNodes) {[void]$Parent.AppendChild($node)}
}

function Add-LivingWorldPreview($Launcher, $Folder, $City) {
    $scene=if ($City.Scene) {$City.Scene} else {'semistatic.xml'}
    if ($City.Key -eq 'downtown') {$scene='holovnaLITE.xml'}
    if ($City.Key -eq 'soviet') {$scene='main_LITE.xml'}
    $source=Read-LivingWorldPreviewScene (Join-Path $Folder $scene)
    $layers=[Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($layer in ($livingWorldPreviewLayers[$City.Key] -split ' ')) {[void]$layers.Add($layer)}
    $context=@{Folder=$Folder; Map=$City.Key; Layers=$layers; Prefabs=@{}; NextPrefab=1}
    [void](New-Item -ItemType Directory -Path (Join-Path $Folder 'living-world-preview') -Force)
    $launcherScript=$Launcher.SelectSingleNode('/scene/script[@file="MOD/living_world_launch.lua"]')
    $launcherScript.SetAttribute('param2','live=true')
    if ($source.DocumentElement.HasAttribute('shadowVolume')) {
        $Launcher.DocumentElement.SetAttribute('shadowVolume',$source.DocumentElement.GetAttribute('shadowVolume'))
    }
    foreach ($node in $source.DocumentElement.ChildNodes) {
        if ($node.NodeType -eq 'Element') {Copy-LivingWorldPreviewNode $node $Launcher.DocumentElement $context}
    }
    if (!$Launcher.SelectSingleNode('//vox|//voxbox|//instance')) {throw "No preview geometry was found for $($City.Name)."}
    if ($City.Key -in 'downtown','fernway') {
        $environment=$Launcher.SelectSingleNode('//environment')
        $fog=if ($City.Key -eq 'downtown') {'145 480 0.7 12'} else {'205 570 0.7 18'}
        if ($environment) {$environment.SetAttribute('fogParams',$fog)}
    }
    if ($City.Key -eq 'houses') {
        $environment=$Launcher.SelectSingleNode('//environment')
        if ($environment) {
            $environment.SetAttribute('template','sunny')
            $environment.SetAttribute('nightlight','false')
        }
    }
    if ($City.Key -eq 'oak') {
        $traffic=$Launcher.CreateElement('script')
        $traffic.SetAttribute('file','MOD/living_world_oak_street.lua')
        $traffic.SetAttribute('param0','preview=true')
        [void]$Launcher.DocumentElement.AppendChild($traffic)
    }
}
