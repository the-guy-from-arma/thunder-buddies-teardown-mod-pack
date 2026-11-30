function Format-RoadVector([double[]] $Values) {
    ($Values | ForEach-Object { $_.ToString('0.###',[Globalization.CultureInfo]::InvariantCulture) }) -join ' '
}

function Add-RoadBox($Parent, [double[]] $Position, [double[]] $Size, $Material, $Color, $Name) {
    $rounded = $Size | ForEach-Object { [int][Math]::Ceiling($_ * 10) }
    $null = Add-Element $Parent 'voxbox' @{
        name=$Name; pos=(Format-RoadVector $Position); size=($rounded -join ' ')
        material=$Material; color=$Color; tags='unbreakable lw_region_road'
    }
}

function Get-RoadCurvePoint($Curve, [double] $T) {
    $u = 1 - $T
    $weights = @(($u*$u*$u), (3*$u*$u*$T), (3*$u*$T*$T), ($T*$T*$T))
    foreach ($axis in 0..2) {
        $coordinate = 0
        for ($point=0; $point -lt 4; $point++) {
            $coordinate += $Curve[$point][$axis] * $weights[$point]
        }
        [double]$coordinate
    }
}

function Add-RoadSpan($Parent, $Start, $End, [double] $Width, [bool] $First, [bool] $Last) {
    $dx = $End[0] - $Start[0]
    $dy = $End[1] - $Start[1]
    $dz = $End[2] - $Start[2]
    $horizontal = [Math]::Sqrt($dx*$dx + $dz*$dz)
    $length = [Math]::Sqrt($horizontal*$horizontal + $dy*$dy)
    $yaw = [Math]::Atan2(-$dz,$dx) * 180 / [Math]::PI
    $pitch = [Math]::Atan2($dy,$horizontal) * 180 / [Math]::PI
    if ($horizontal -lt .25 -or [Math]::Abs($dy / $horizontal) -gt .1) {
        throw "The road span is too short or steep at $Start."
    }
    $heading = Add-Element $Parent 'group' @{
        pos=(Format-RoadVector $Start); rot=(Format-RoadVector @(0,$yaw,0))
    }
    $deck = Add-Element $heading 'group' @{rot=(Format-RoadVector @(0,0,$pitch))}
    $half = $Width / 2
    $overlapBefore = if ($First) { .15 } else { .8 }
    $overlapAfter = if ($Last) { .15 } else { .8 }
    $span = $length + $overlapBefore + $overlapAfter
    Add-RoadBox $deck @((-$overlapBefore),-.5,(-$half)) @($span,.5,$Width) 'masonry' '0.19 0.19 0.18' 'Asphalt deck'
    Add-RoadBox $deck @(0,-.4,-.06) @([Math]::Min(3,$length*.6),.5,.12) 'masonry' '0.65 0.55 0.26' 'Center stripe'
    foreach ($side in @(-1,1)) {
        $edge = ($half - .22)*$side - .1
        $stripe = ($half - .85)*$side - .05
        Add-RoadBox $deck @((-$overlapBefore),-.42,$stripe) @($span,.5,.1) 'masonry' '0.53 0.53 0.49' 'Edge stripe'
        if (!$First -and !$Last) {
            Add-RoadBox $deck @((-$overlapBefore),-.3,$edge) @($span,.8,.2) 'metal' '0.36 0.39 0.40' 'Guardrail'
        }
    }
}

function Add-RegionRoads($Root, $Routes) {
    $roads = Add-Element $Root 'group' @{name='District roads'}
    foreach ($route in $Routes) {
        $road = Add-Element $roads 'group' @{name=$route.Name}
        for ($curveIndex=0; $curveIndex -lt $route.Curves.Count; $curveIndex++) {
            $curve = $route.Curves[$curveIndex]
            $steps = [int][Math]::Ceiling($curve.Segments)
            $start = $curve.Points[0]
            for ($index=1; $index -le $steps; $index++) {
                $end = @(Get-RoadCurvePoint $curve.Points ($index / $steps))
                $first = $curveIndex -eq 0 -and $index -eq 1
                $last = $curveIndex -eq $route.Curves.Count-1 -and $index -eq $steps
                $fraction = ($index-1) / [Math]::Max(1,$steps-1)
                $width = $curve.StartWidth + ($curve.EndWidth - $curve.StartWidth)*$fraction
                Add-RoadSpan $road $start $end $width $first $last
                $start = $end
            }
        }
    }
}
