# Lead Dev's Codex, 2026-10-23. Read-only place inspection; never starts Studio or changes the place.
param([Parameter(Mandatory=$true)][string]$Place, [Parameter(Mandatory=$true)][string]$ExpectedSha256, [Parameter(Mandatory=$true)][string]$Destination)
$ErrorActionPreference = 'Stop'
if (Test-Path -LiteralPath $Destination) { throw 'Destination must be new' }
$actual = (Get-FileHash -LiteralPath $Place -Algorithm SHA256).Hash.ToLowerInvariant()
if ($actual -ne $ExpectedSha256.ToLowerInvariant()) { throw 'Place hash mismatch' }
[xml]$document = Get-Content -Raw -Encoding UTF8 -LiteralPath $Place
$records = [System.Collections.Generic.List[object]]::new()
function Visit-Item($item, [string]$prefix) {
    $name = $item.Properties.SelectSingleNode('*[@name="Name"]').InnerText
    $itemPath = if ($prefix) { "$prefix/$name" } else { $name }
    $source = $item.Properties.SelectSingleNode('*[@name="Source"]')
    if ($source) { $records.Add([pscustomobject]@{ path=$itemPath; class=$item.GetAttribute('class'); source=$source.InnerText }) }
    foreach ($child in $item.SelectNodes('Item')) { Visit-Item $child $itemPath }
}
foreach ($item in $document.roblox.SelectNodes('Item')) { Visit-Item $item '' }
$lighting = $document.SelectSingleNode('/roblox/Item[@class="Lighting"]/Properties')
$out = [pscustomobject]@{ placeSha256=$actual; scripts=@($records.ToArray()); lightingXml=$lighting.OuterXml; scope='Embedded script/property evidence only; no original project, tests, or Git ancestry recovered.' }
New-Item -ItemType Directory -Path $Destination | Out-Null
$utf8 = [System.Text.UTF8Encoding]::new($false)
[System.IO.File]::WriteAllText((Join-Path $Destination 'place-evidence.json'), ($out | ConvertTo-Json -Depth 8), $utf8)
Write-Output "Verified place $actual; extracted $($records.Count) script records."
