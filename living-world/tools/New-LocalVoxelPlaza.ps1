param(
    [Parameter(Mandatory)] [string] $WorkshopMap,
    [string] $ModRoot = (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Teardown/mods')
)

$ErrorActionPreference = 'Stop'
$source = Get-Item -LiteralPath $WorkshopMap
if (-not $source.PSIsContainer -or $source.Name -ne '2430961153') {
    throw 'Select the installed Voxel Plaza Workshop item 2430961153.'
}
foreach ($required in 'info.txt','main.xml','level.xml') {
    if (-not (Test-Path -LiteralPath (Join-Path $source.FullName $required) -PathType Leaf)) {
        throw "Voxel Plaza is missing $required. Let Steam finish downloading the map."
    }
}

$root = Get-Item -LiteralPath $ModRoot
$editionName = 'thunder_buddies_voxel_plaza'
$destination = Join-Path $root.FullName $editionName
if (Test-Path -LiteralPath $destination) { throw "The local edition already exists at $destination." }
$staging = Join-Path $root.FullName ($editionName + '.staging-' + [Guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $staging)

Get-ChildItem -LiteralPath $source.FullName -Force | Where-Object { $_.Name -ne 'id.txt' } |
    ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $staging -Recurse -Force }

Rename-Item -LiteralPath (Join-Path $staging 'main.xml') -NewName 'voxel-plaza-menu.xml'
foreach ($file in 'main.xml','living_world_launch.lua') {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot "local-voxel-plaza/$file") -Destination $staging
}

$metadata = Join-Path $staging 'info.txt'
$lines = @(Get-Content -LiteralPath $metadata)
for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -match '^name\s*=') {
        $lines[$i] = 'name = Thunder Buddies: Living World - Voxel Plaza'
    } elseif ($lines[$i] -match '^description\s*=') {
        $lines[$i] = 'description = Local Living World edition. Original map by o_O-r. Play opens the city with building physics enabled. Use F6 for Thunder Buddies Dispatch.'
    }
}
[IO.File]::WriteAllLines($metadata, $lines, [Text.UTF8Encoding]::new($false))
Rename-Item -LiteralPath $staging -NewName $editionName
Write-Output $destination
