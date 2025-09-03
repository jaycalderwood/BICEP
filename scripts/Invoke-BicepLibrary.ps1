[CmdletBinding()]
param(
  [string]$TemplatesRoot = (Join-Path $PSScriptRoot ".." "templates"),
  [string]$ParamsRoot    = (Join-Path $PSScriptRoot ".." "params"),
  [string]$LogsRoot      = (Join-Path $PSScriptRoot ".." "logs"),
  [string]$DefaultLocation = "eastus",
  [ValidateSet("ResourceGroup","Subscription","ManagementGroup","Tenant")]
  [string]$DefaultScope = "ResourceGroup",
  [string]$DefaultResourceGroup = "bicep-lib-rg",
  [switch]$UseRegistryModules
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
New-Item -ItemType Directory -Force -Path $LogsRoot | Out-Null

function Write-Title([string]$text) { Write-Host "`n==== $text ====" -ForegroundColor Cyan }
function Pause-Enter { Read-Host "Press ENTER to continue" | Out-Null }

function Get-CategoryFolders([string]$root) {
  Get-ChildItem -Path $root -Directory | Where-Object { $_.Name -notmatch '^wrappers$' } | Sort-Object Name
}

function Get-BicepFiles([string]$root) {
  Get-ChildItem -Path $root -Filter *.bicep -Recurse | Sort-Object FullName
}

function Select-FromList {
  param([Parameter(Mandatory)][array]$Items, [string]$Prompt = "Select index")
  for ($i=0; $i -lt $Items.Count; $i++) {
    $label = $Items[$i]
    if ($label -is [System.IO.FileInfo]) { $label = $Items[$i].FullName }
    "{0,3}) {1}" -f $i, $label | Write-Host
  }
  $sel = Read-Host $Prompt
  if ([int]::TryParse($sel, [ref]$null)) {
    $idx = [int]$sel
    if ($idx -ge 0 -and $idx -lt $Items.Count) { return $Items[$idx] }
  }
  Write-Warning "Invalid selection."
  return $null
}

function Read-ParamsFile([string]$TemplatePath, [string]$ParamsRoot) {
  $name = [IO.Path]::GetFileNameWithoutExtension($TemplatePath) + ".parameters.json"
  $dir  = Split-Path $TemplatePath -Parent
  $candidate1 = Join-Path $ParamsRoot $name
  $candidate2 = Join-Path $dir $name
  foreach ($c in @($candidate1,$candidate2)) { if (Test-Path $c) { return $c } }
  return $null
}

function Ensure-RG([string]$rg, [string]$loc) {
  if (-not (Get-Module -ListAvailable -Name Az.Accounts)) { throw "Az.Accounts required. Run ./scripts/Install-Prereqs.ps1" }
  try { if (-not (Get-AzContext)) { Connect-AzAccount -UseDeviceAuthentication | Out-Null } } catch { Connect-AzAccount -UseDeviceAuthentication | Out-Null }
  if (-not (Get-AzResourceGroup -Name $rg -ErrorAction SilentlyContinue)) {
    New-AzResourceGroup -Name $rg -Location $loc | Out-Null
  }
}

function WhatIf-Template {
  param([Parameter(Mandatory)][string]$TemplatePath,[string]$ParametersPath,[string]$Location = $DefaultLocation,[ValidateSet("ResourceGroup","Subscription","ManagementGroup","Tenant")][string]$Scope = $DefaultScope,[string]$ResourceGroupName = $DefaultResourceGroup)
  $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
  $log = Join-Path $LogsRoot "whatif-$stamp.log"
  Write-Title ("WHAT-IF ({0}) [{1}]" -f $Scope, ($UseRegistryModules ? "Registry" : "Local"))
  Write-Host "Template: $TemplatePath"
  if ($ParametersPath) { Write-Host "Params:   $ParametersPath" }
  switch ($Scope) {
    "ResourceGroup" {
      Ensure-RG -rg $ResourceGroupName -loc $Location
      . "$PSScriptRoot\Test-BicepDeployment.ps1" -TemplatePath $TemplatePath -ParametersPath $ParametersPath -Location $Location -Scope $Scope -ResourceGroupName $ResourceGroupName 2>&1 | Tee-Object -FilePath $log
    }
    default {
      . "$PSScriptRoot\Test-BicepDeployment.ps1" -TemplatePath $TemplatePath -ParametersPath $ParametersPath -Location $Location -Scope $Scope 2>&1 | Tee-Object -FilePath $log
    }
  }
  Write-Host "Log saved: $log"
}

function Deploy-Template {
  param([Parameter(Mandatory)][string]$TemplatePath,[string]$ParametersPath,[string]$Location = $DefaultLocation,[ValidateSet("ResourceGroup","Subscription","ManagementGroup","Tenant")][string]$Scope = $DefaultScope,[string]$ResourceGroupName = $DefaultResourceGroup)
  $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
  $log = Join-Path $LogsRoot "deploy-$stamp.log"
  Write-Title ("DEPLOY ({0}) [{1}]" -f $Scope, ($UseRegistryModules ? "Registry" : "Local"))
  Write-Host "Template: $TemplatePath"
  if ($ParametersPath) { Write-Host "Params:   $ParametersPath" }
  switch ($Scope) {
    "ResourceGroup" {
      Ensure-RG -rg $ResourceGroupName -loc $Location
      . "$PSScriptRoot\New-BicepDeployment.ps1" -TemplatePath $TemplatePath -ParametersPath $ParametersPath -Location $Location -Scope $Scope -ResourceGroupName $ResourceGroupName 2>&1 | Tee-Object -FilePath $log
    }
    default {
      . "$PSScriptRoot\New-BicepDeployment.ps1" -TemplatePath $TemplatePath -ParametersPath $ParametersPath -Location $Location -Scope $Scope 2>&1 | Tee-Object -FilePath $log
    }
  }
  Write-Host "Log saved: $log"
}

function New-ParamsSkeleton {
  param([Parameter(Mandatory)][string]$TemplatePath,[string]$OutDir = $ParamsRoot)
  $base = [IO.Path]::GetFileNameWithoutExtension($TemplatePath)
  $out = Join-Path $OutDir ($base + ".parameters.json")
  New-Item -ItemType Directory -Force -Path (Split-Path $out) | Out-Null
  $bicep = Get-Command bicep -ErrorAction SilentlyContinue
  if ($bicep) {
    try {
      bicep generate-params --file $TemplatePath --outfile $out
      Write-Host "Generated: $out"
      return $out
    } catch {
      Write-Warning "bicep generate-params failed; using fallback parse."
    }
  }
  # Fallback naive parse
  $lines = Get-Content -Path $TemplatePath
  $params = @{}
  foreach ($ln in $lines) {
    if ($ln -match '^\s*param\s+([A-Za-z_]\w*)\s+([A-Za-z_][\w<>\[\]]*)') {
      $pname = $Matches[1]
      $params[$pname] = @{ "value" = "" }
    }
  }
  $obj = @{
    '$schema' = 'https://schema.management.azure.com/schemas/2019-04-01/deploymentParameters.json#'
    contentVersion = '1.0.0.0'
    parameters = $params
  }
  $json = $obj | ConvertTo-Json -Depth 10
  Set-Content -Path $out -Value $json -Encoding utf8
  Write-Host "Generated (fallback): $out"
  return $out
}

function List-TemplatesByCategory {
  param([string]$Root = $TemplatesRoot)
  Write-Title "Categories"
  $cats = Get-CategoryFolders -root $Root
  if (-not $cats) { Write-Warning "No categories found."; return $null }
  $cat = Select-FromList -Items $cats -Prompt "Select category index"
  if (-not $cat) { return $null }
  $files = Get-BicepFiles -root $cat.FullName
  if (-not $files) { Write-Warning "No templates under $($cat.Name)."; return $null }
  $sel = Select-FromList -Items $files -Prompt "Select template index"
  return $sel
}

function Search-Templates {
  param([string]$Term)
  $files = Get-BicepFiles -root $TemplatesRoot | Where-Object { $_.FullName -match $Term }
  if (-not $files) { Write-Host "No matches."; return $null }
  $sel = Select-FromList -Items $files -Prompt "Select template index"
  return $sel
}

function Toggle-Registry { $script:UseRegistryModules = -not $UseRegistryModules; Write-Host ("Source set to: " + ($UseRegistryModules ? "Registry Module" : "Local Templates")) -ForegroundColor Yellow }

function Create-RegistryWrapper {
  $mod = Read-Host "Registry module reference (e.g., br/public:avm/res/network/virtual-network:0.18.0)"
  $count = Read-Host "How many parameters to pass? (0 for none)"
  $ht = @{}
  if (($count -as [int]) -gt 0) {
    1..($count -as [int]) | ForEach-Object {
      $k = Read-Host "Param name"
      $v = Read-Host "Param value"
      $ht[$k] = $v
    }
  }
  $wrapper = & "$PSScriptRoot\New-RegistryModuleWrapper.ps1" -ModuleRef $mod -Parameters $ht
  if ($wrapper) {
    $global:__lastTemplate = (Resolve-Path $wrapper).Path
    $global:__lastParams = $null
    Write-Host "Wrapper selected as current template. Use What-If or Deploy." -ForegroundColor Green
  }
}

function Sync-AVM {
  $ver = Read-Host "Enter AVM module version to reference (e.g., 0.18.0)"
  $includePtn = Read-Host "Include Pattern modules? (y/n)"
  $includeUtil = Read-Host "Include Utility modules? (y/n)"
  $args = @("-Version $ver")
  if ($includePtn -match 'y') { $args += "-IncludePatterns" }
  if ($includeUtil -match 'y') { $args += "-IncludeUtilities" }
  Write-Title "Syncing AVM wrappers..."
  pwsh -NoLogo -NoProfile -Command "./scripts/Sync-AVMModules.ps1 $($args -join ' ')"

  $idx = Join-Path $TemplatesRoot "wrappers/avm/wrappers.index.json"
  if (Test-Path $idx) {
    Write-Host "Loaded wrapper index: $idx"
  } else {
    Write-Warning "Wrapper index not found."
  }
}

function Pick-AVMWrapper {
  $idx = Join-Path $TemplatesRoot "wrappers/avm/wrappers.index.json"
  if (-not (Test-Path $idx)) {
    Write-Warning "No AVM wrappers index found. Run 'Sync AVM wrappers' first."
    return
  }
  $data = Get-Content -Raw -Path $idx | ConvertFrom-Json
  if (-not $data) { Write-Warning "Index empty."; return }
  $items = $data | ForEach-Object { $_.path }
  $sel = Select-FromList -Items $items -Prompt "Select AVM wrapper index"
  if ($sel) {
    $global:__lastTemplate = $sel
    $global:__lastParams = $null
    Write-Host "Selected: $sel" -ForegroundColor Green
  }
}

function Import-Quickstarts {
  $flt = Read-Host "Optional filter regex (e.g., microsoft.network|microsoft.sql). Leave blank for all."
  if ($flt) {
    pwsh -NoLogo -NoProfile -Command "./scripts/Import-QuickstartsToBicep.ps1 -Filter '$flt'"
  } else {
    pwsh -NoLogo -NoProfile -Command "./scripts/Import-QuickstartsToBicep.ps1"
  }
}

function Build-All {
  Write-Title "Building all .bicep templates (validation)"
  $files = Get-BicepFiles -root $TemplatesRoot
  foreach ($f in $files) {
    try {
      az bicep build --file $f.FullName | Out-Null
      Write-Host "OK: $($f.FullName)"
    } catch {
      Write-Warning "Build failed: $($f.FullName) - $($_.Exception.Message)"
    }
  }
}

# -------- Main loop --------
while ($true) {
  Write-Title ("Bicep Library Mega Menu [" + ($UseRegistryModules ? "Registry" : "Local") + $("]"))
  if ($global:__lastTemplate) {
    Write-Host ("Current template: " + $global:__lastTemplate) -ForegroundColor DarkGray
    if ($global:__lastParams) { Write-Host ("Current params:   " + $global:__lastParams) -ForegroundColor DarkGray }
  }
  Write-Host "1) Explore templates by category"
  Write-Host "2) Search templates"
  Write-Host "3) What-If (preview) current selection"
  Write-Host "4) Deploy current selection"
  Write-Host "5) Generate parameters skeleton for current selection"
  Write-Host "6) Change defaults (location/scope/resource group)"
  Write-Host "7) Toggle source (Local/Registry)"
  Write-Host "8) Create registry module wrapper (ad-hoc)"
  Write-Host "9) Sync AVM wrappers (ALL modules)"
  Write-Host "10) Pick AVM wrapper from index"
  Write-Host "11) Import Quickstarts (ARM->Bicep)"
  Write-Host "12) Build all templates (validate)"
  Write-Host "0) Exit"
  $choice = Read-Host "Choose"

  switch ($choice) {
    '1' {
      $sel = List-TemplatesByCategory
      if ($sel) { $global:__lastTemplate = $sel.FullName; $global:__lastParams = Read-ParamsFile -TemplatePath $sel.FullName -ParamsRoot $ParamsRoot }
    }
    '2' {
      $term = Read-Host "Search term (regex ok)"
      $sel = Search-Templates -Term $term
      if ($sel) { $global:__lastTemplate = $sel.FullName; $global:__lastParams = Read-ParamsFile -TemplatePath $sel.FullName -ParamsRoot $ParamsRoot }
    }
    '3' {
      if (-not $global:__lastTemplate) { Write-Warning "Select a template first (1 or 2)"; break }
      WhatIf-Template -TemplatePath $global:__lastTemplate -ParametersPath $global:__lastParams -Location $DefaultLocation -Scope $DefaultScope -ResourceGroupName $DefaultResourceGroup
      Pause-Enter
    }
    '4' {
      if (-not $global:__lastTemplate) { Write-Warning "Select a template first (1 or 2)"; break }
      Deploy-Template -TemplatePath $global:__lastTemplate -ParametersPath $global:__lastParams -Location $DefaultLocation -Scope $DefaultScope -ResourceGroupName $DefaultResourceGroup
      Pause-Enter
    }
    '5' {
      if (-not $global:__lastTemplate) { Write-Warning "Select a template first (1 or 2)"; break }
      $out = New-ParamsSkeleton -TemplatePath $global:__lastTemplate -OutDir $ParamsRoot
      if ($out) { $global:__lastParams = $out }
      Pause-Enter
    }
    '6' {
      $DefaultLocation = Read-Host "Azure location (current: $DefaultLocation)"
      $DefaultScope = Read-Host "Scope [ResourceGroup|Subscription|ManagementGroup|Tenant] (current: $DefaultScope)"
      $DefaultResourceGroup = Read-Host "Default Resource Group (current: $DefaultResourceGroup)"
    }
    '7' { Toggle-Registry }
    '8' { Create-RegistryWrapper; Pause-Enter }
    '9' { Sync-AVM; Pause-Enter }
    '10' { Pick-AVMWrapper; Pause-Enter }
    '11' { Import-Quickstarts; Pause-Enter }
    '12' { Build-All; Pause-Enter }
    '0' { break }
    default { Write-Warning "Invalid option." }
  }
}
