function Format-RoadVector([double[]] $Values) {
    ($Values | ForEach-Object { $_.ToString('0.###',[Globalization.CultureInfo]::InvariantCulture) }) -join ' '
}

function Add-RoadBox($Parent, $Name, [double[]] $Position, [double[]] $Size, $Material, $Color) {
    $voxels = $Size | ForEach-Object { [int][Math]::Round($_ * 10) }
    $null = Add-Element $Parent 'voxbox' @{
        name=$Name; pos=(Format-RoadVector $Position); size=($voxels -join ' ')
        material=$Material; color=$Color; tags='unbreakable lw_region_road'
    }
}

function Add-GapTerrain($Parent, [double] $From, [double] $To) {
    # Extend the low ground slightly underneath the two banks to hide their seams.
    $terrain = Add-Element $Parent 'group' @{name='Road embankment terrain'}
    for ($x=$From-2.4; $x -lt $To+2.4; $x+=24) {
        $length = [Math]::Min(24,$To+2.4-$x)
        for ($z=-168; $z -lt -32; $z+=24) {
            $width = [Math]::Min(24,-32-$z)
            Add-RoadBox $terrain 'Turf' @($x,.3,$z) @($length,.3,$width) 'dirt' '0.23 0.29 0.16'
        }
    }
}

function Add-RegionRoads($Root) {
    # The surveyed road edges share the Oak Street centerline at Z = -100.2.
    $links = @(
        @{ Key='acacia'; Name='Acacia approach'; From=-256.9; To=-160.1; FromHeight=6.3; ToHeight=6.3; FromWidth=10.2; ToWidth=16.6 }
        @{ Key='houses'; Name="Grandma's House approach"; From=142.9; To=302.8; FromHeight=6.3; ToHeight=6.3; FromWidth=16.6; ToWidth=10.6 }
    )
    $center = -100.2
    $roads = Add-Element $Root 'group' @{name='District roads'}
    foreach ($link in $links) {
        $road = Add-Element $roads 'group' @{name=$link.Name}
        Add-GapTerrain $road $link.From $link.To
        $null = Add-Element $road 'location' @{pos=(Format-RoadVector @($link.From,$link.FromHeight,$center));tags="lw_road_$($link.Key)_west"}
        $null = Add-Element $road 'location' @{pos=(Format-RoadVector @($link.To,$link.ToHeight,$center));tags="lw_road_$($link.Key)_east"}
        $distance = $link.To - $link.From
        $rise = $link.ToHeight - $link.FromHeight
        $grade = [Math]::Atan2($rise,$distance)
        $count = [int][Math]::Ceiling($distance/12)
        $step = $distance / $count
        $span = $step / [Math]::Cos($grade) + .34
        for ($index=0; $index -lt $count; $index++) {
            $progress = $index / $count
            $x = $link.From + $step*$index
            $y = $link.FromHeight + $rise*$progress
            $width = $link.FromWidth + ($link.ToWidth - $link.FromWidth)*$index/($count-1)
            $half = $width/2
            $section = Add-Element $road 'group' @{
                pos=(Format-RoadVector @($x,$y,$center)); rot=(Format-RoadVector @(0,0,($grade*180/[Math]::PI)))
            }
            Add-RoadBox $section 'Road base' @(-.17,-5.7,(-$half)) @($span,5.2,$width) 'rock' '0.34 0.26 0.19'
            $deck = Add-Element $section 'voxscript' @{
                name='Asphalt deck'; pos=(Format-RoadVector @(-.17,-.5,(-$half))); texture='6 0.35'
                file='MOD/region-pavement.lua'; tags='unbreakable lw_region_road'
            }
            $null = Add-Element $deck 'parameters' @{length=[int][Math]::Round(10*$span); width=[int][Math]::Round(10*$width)}
            foreach ($side in -1,1) {
                if ($index -gt 0 -and $index -lt $count-1) {
                    $shoulder = if ($side -eq -1) { -$half-1.4 } else { $half }
                    Add-RoadBox $section 'Gravel shoulder' @(-.17,-.6,$shoulder) @($span,.5,1.4) 'masonry' '0.40 0.36 0.29'
                    $edge = ($half-.16)*$side-.1
                    Add-RoadBox $section 'Guardrail' @(-.17,-.1,$edge) @($span,.7,.2) 'metal' '0.42 0.44 0.45'
                }
            }
        }
    }
}
