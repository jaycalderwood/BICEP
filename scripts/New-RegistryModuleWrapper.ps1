[CmdletBinding()]
param(
  [Parameter(Mandatory)][string]$ModuleRef,
  [Parameter()][hashtable]$Parameters = @{},
  [Parameter()][string]$OutFile = (Join-Path $PSScriptRoot ".." "templates" "wrappers" ("wrapper-" + ((Get-Date).ToString("yyyyMMdd-HHmmss")) + ".bicep"))
)
New-Item -ItemType Directory -Force -Path (Split-Path $OutFile) | Out-Null

# Create param declarations and pass-throughs from the hashtable keys
$decl = ($Parameters.Keys | ForEach-Object { "param $_ string" }) -join "`n"
$pass = ($Parameters.Keys | ForEach-Object { "    $_: $_" }) -join "`n"

$bicep = @"
targetScope = 'resourceGroup'
$decl

module mod '$ModuleRef' = {
  name: 'mod-deploy'
  params: {
$pass
  }
}
"@
$bicep | Set-Content -Path $OutFile -Encoding utf8
Write-Host "Wrapper created at: $OutFile"
$OutFile
