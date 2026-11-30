function Install-LivingWorldIronridgeSigns($Xml, $Folder) {
    $original = 'MOD/vox/bright.vox'
    $replacement = 'MOD/vox/living-world-ironridge.vox'
    $signs = $Xml.SelectNodes("//vox[@object='bright2' and (@file='$original' or @file='$replacement')]")
    if ($signs.Count -ne 3) { throw 'The three Ironridge nameplates could not be located.' }

    $glyphs = @{
        I=@('11111','00100','00100','00100','00100','00100','11111')
        R=@('11110','10001','10001','11110','10100','10010','10001')
        O=@('01110','10001','10001','10001','10001','10001','01110')
        N=@('10001','11001','11001','10101','10011','10011','10001')
        D=@('11110','10001','10001','10001','10001','10001','11110')
        G=@('01111','10000','10000','10111','10001','10001','01111')
        E=@('11111','10000','10000','11110','10000','10000','11111')
    }
    $voxels = [Collections.Generic.List[byte]]::new()
    $letter = 0
    foreach ($character in 'IRONRIDGE'.ToCharArray()) {
        $glyph = $glyphs[[string]$character]
        for ($row = 0; $row -lt 7; $row++) {
            for ($column = 0; $column -lt 5; $column++) {
                if ($glyph[$row][$column] -ne '1') { continue }
                $x = 3 + 12 * $letter + 2 * $column
                $z = 27 - 2 * $row
                for ($dx = 0; $dx -lt 2; $dx++) {
                    for ($dz = 0; $dz -lt 2; $dz++) {
                        for ($y = 0; $y -lt 7; $y++) {
                            $material = if ($y -in 0,6) { 1 } else { 89 }
                            $voxels.AddRange([byte[]]@(($x+$dx),$y,($z+$dz),$material))
                        }
                    }
                }
            }
        }
        $letter++
    }

    # Keep the original mesh's pivot, palette, thickness and lower line.
    $bytes = [IO.File]::ReadAllBytes((Join-Path $Folder 'vox/bright.vox'))
    if ([Text.Encoding]::ASCII.GetString($bytes,0,4) -ne 'VOX ' -or
        [Text.Encoding]::ASCII.GetString($bytes,8,4) -ne 'MAIN' -or [BitConverter]::ToInt32($bytes,12) -ne 0) {
        throw 'Ironridge nameplate has an unexpected file layout.'
    }
    $stream = [IO.MemoryStream]::new()
    $writer = [IO.BinaryWriter]::new($stream)
    try {
        $writer.Write($bytes,0,20)
        $models = 0
        for ($offset = 20; $offset -lt $bytes.Length; $offset = $finish) {
            $kind = [Text.Encoding]::ASCII.GetString($bytes,$offset,4)
            $data = $offset + 12
            $size = [BitConverter]::ToInt32($bytes,$offset+4)
            $finish = $data + $size
            if ($size -lt 0 -or $finish -gt $bytes.Length -or [BitConverter]::ToInt32($bytes,$offset+8) -ne 0) {
                throw 'Ironridge nameplate has an unsupported VOX chunk.'
            }
            if ($kind -eq 'SIZE') {
                if ($size -ne 12 -or [BitConverter]::ToInt32($bytes,$data) -ne 151 -or
                    [BitConverter]::ToInt32($bytes,$data+4) -ne 7 -or [BitConverter]::ToInt32($bytes,$data+8) -ne 29) {
                    throw 'Ironridge nameplate dimensions changed in the Workshop revision.'
                }
            }
            if ($kind -ne 'XYZI') {
                $writer.Write($bytes,$offset,($finish-$offset))
                continue
            }
            $models++
            $lowerLine = [Collections.Generic.List[byte]]::new()
            for ($position = $data + 4; $position -lt $finish; $position += 4) {
                if ($bytes[$position+2] -lt 13) {
                    $lowerLine.AddRange([byte[]]$bytes[$position..($position+3)])
                }
            }
            $materialCount = $lowerLine.Count + $voxels.Count
            $writer.Write($bytes,$offset,4)
            $writer.Write([int]($materialCount+4))
            $writer.Write([int]0)
            $writer.Write([int]($materialCount/4))
            $writer.Write($lowerLine.ToArray())
            $writer.Write($voxels.ToArray())
        }
        if ($models -ne 2) { throw 'Ironridge nameplate model count changed.' }
        $stream.Position = 16
        $writer.Write([int]($stream.Length-20))
        [IO.File]::WriteAllBytes((Join-Path $Folder 'vox/living-world-ironridge.vox'),$stream.ToArray())
    } finally {
        $writer.Dispose()
    }
    foreach ($sign in $signs) { $sign.SetAttribute('file',$replacement) }
}
