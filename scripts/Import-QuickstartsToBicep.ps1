[CmdletBinding()]
param(
  [string]$Repo = "https://github.com/Azure/azure-quickstart-templates",
  [string]$Branch = "master",
  [string]$Destination = (Join-Path $PSScriptRoot "..\templates\quickstarts"),
  [string]$Filter = ""  # e.g. "microsoft.network|microsoft.sql"
)

$ErrorActionPreference = "Stop"
$work = Join-Path $env:TEMP ("quickstarts-" + [guid]::NewGuid())

git --version | Out-Null
bicep --version | Out-Null

Write-Host "Cloning $Repo ($Branch) ..."
git clone --depth 1 --branch $Branch $Repo $work | Out-Null

$armFiles = Get-ChildItem -Path $work -Recurse -Filter "*.json" | Where-Object {
  $_.FullName -match "\\quickstarts\\" -and (Get-Content $_.FullName -TotalCount 1) -match '"$schema"'  # rough filter
}

if ($Filter) {
  $armFiles = $armFiles | Where-Object { $_.FullName -match $Filter }
}

New-Item -ItemType Directory -Force -Path $Destination | Out-Null

foreach ($arm in $armFiles) {
  $rel = ($arm.FullName.Substring($work.Length)).TrimStart('\').Replace('\','/')
  $target = Join-Path $Destination ($rel -replace '\.json$', '.bicep')
  New-Item -ItemType Directory -Force -Path (Split-Path $target) | Out-Null
  Write-Host "Decompiling: $rel"
  bicep decompile $arm.FullName --outfile $target | Out-Null
}

Write-Host "Done. Output under $Destination"
