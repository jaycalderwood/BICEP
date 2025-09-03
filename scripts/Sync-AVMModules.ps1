[CmdletBinding()]
param(
  [string]$IndexUrl = 'https://azure.github.io/Azure-Verified-Modules/indexes/bicep/',
  [string]$WrappersRoot = (Join-Path $PSScriptRoot '..\templates\wrappers\avm'),
  [string]$Version = '0.0.0',  # set to a concrete tag like 0.18.0 later
  [switch]$IncludePatterns,
  [switch]$IncludeUtilities,
  [switch]$VerboseOutput
)

Write-Host "Fetching AVM index from $IndexUrl ..."
try {
  $resp = Invoke-WebRequest -Uri $IndexUrl -UseBasicParsing -ErrorAction Stop
} catch {
  Write-Error "Failed to download AVM index from $IndexUrl. $_"
  exit 1
}

# Extract module monikers like "avm.res.storage.storage-account", "avm.ptn.network.hub-networking", etc.
$mods = [System.Collections.Generic.HashSet[string]]::new()
$regex = [regex]'avm\.(res|ptn|util)\.[a-z0-9\.\-]+'
foreach ($m in ($regex.Matches($resp.Content))) {
  $mods.Add($m.Value) | Out-Null
}

# Filter selection
$selected = $mods | Where-Object {
  $_.StartsWith('avm.res.') -or
  ($IncludePatterns.IsPresent -and $_.StartsWith('avm.ptn.')) -or
  ($IncludeUtilities.IsPresent -and $_.StartsWith('avm.util.'))
} | Sort-Object

if (-not $selected) {
  Write-Warning "No modules found on the index page. The format may have changed."
  exit 2
}

# Create wrappers
New-Item -ItemType Directory -Force -Path $WrappersRoot | Out-Null
$created = 0
$manifest = @()

foreach ($moniker in $selected) {
  # e.g., avm.res.storage.storage-account -> avm/res/storage/storage-account
  $repoPath = ($moniker -replace '\.', '/')
  $fileSafe = ($moniker -replace '\.', '-')
  $wrapperPath = Join-Path $WrappersRoot "$fileSafe.bicep"

  $ref = "br/public:$repoPath:$Version"
  $content = @"
targetScope = 'resourceGroup'
@description('Wrapper for $moniker [$Version]')
param name string = '$fileSafe-example'
param location string = resourceGroup().location

module avm_mod '$ref' = {
  name: 'deploy-$fileSafe'
  params: {
    // TODO: supply required params for $moniker
  }
}

output id string = avm_mod.outputs?['id'] ?? ''
"@

  Set-Content -LiteralPath $wrapperPath -Value $content -Force -Encoding UTF8
  $created++
  $manifest += [pscustomobject]@{ moniker = $moniker; path = $wrapperPath; ref = $ref }
  if ($VerboseOutput) { Write-Host "Created: $wrapperPath" }
}

# Save an index for wrappers
$idxPath = Join-Path $WrappersRoot 'wrappers.index.json'
$manifest | ConvertTo-Json -Depth 5 | Out-File -FilePath $idxPath -Encoding UTF8

Write-Host "Created $created wrappers under $WrappersRoot"
Write-Host "Manifest written to $idxPath"
