function Add-LivingWorldOakStreetLife($Xml, $Folder, $Assets) {
    $legacyMenu=$Xml.SelectSingleNode('/scene/script[@file="main.lua" or @file="MOD/main.lua"]')
    if ($legacyMenu) {[void]$legacyMenu.ParentNode.RemoveChild($legacyMenu)}
    Move-LivingWorldOakLegacyMenu $Folder
    $scriptPath='MOD/living_world_oak_street.lua'
    $script=$Xml.SelectSingleNode("/scene/script[@file='$scriptPath']")
    if (!$script) {
        $script=$Xml.CreateElement('script')
        $script.SetAttribute('file',$scriptPath)
        [void]$Xml.DocumentElement.AppendChild($script)
    }
    $script.RemoveAll()
    $script.SetAttribute('file',$scriptPath)
    $location=$Xml.CreateElement('location')
    $location.SetAttribute('layer','LWStreetLife')
    $location.SetAttribute('tags','lw_oak_life')
    [void]$script.AppendChild($location)
    Copy-Item -LiteralPath (Join-Path $Assets 'living_world_oak_street.lua') -Destination $Folder -Force
    $sources=@{sedan='generic_sedan_red';wagon='generic_stationwagon_blue_dark'}
    foreach ($vehicle in $sources.Keys) {
        $source=Join-Path $Folder "Vox/Vehicles/$($sources[$vehicle]).xml"
        $prefab=[System.Xml.XmlDocument]::new()
        $prefab.Load($source)
        $root=$prefab.SelectSingleNode('/prefab/group[vehicle]')
        if (!$root) {throw "Oak Street traffic prefab has no vehicle group: $source"}
        $root.SetAttribute('pos','0 0 0')
        $root.SetAttribute('rot','0 0 0')
        $prefab.Save((Join-Path $Folder "living-world-oak-$vehicle.xml"))
    }
}
function Move-LivingWorldOakLegacyMenu($Folder) {
    $original=Join-Path $Folder 'main.lua'
    if (!(Test-Path -LiteralPath $original -PathType Leaf)) {return}

    # Teardown can also load root main.lua automatically from the active map mod.
    $legacy='oak-original-menu.lua'
    Move-Item -LiteralPath $original -Destination (Join-Path $Folder $legacy)
    foreach ($filename in '1845.xml','1905.xml','1965.xml','bright valley.xml','courtroom.xml') {
        $path=Join-Path $Folder $filename
        if (!(Test-Path -LiteralPath $path -PathType Leaf)) {continue}
        $scene=Get-Scene $path
        $menu=$scene.SelectSingleNode('//script[@file="main.lua" or @file="MOD/main.lua"]')
        if (!$menu) {continue}
        $menu.SetAttribute('file',"MOD/$legacy")
        Save-Scene $scene $path
    }
}
