[CmdletBinding()]
param(
  [Parameter(Mandatory)][string]$TemplatePath,
  [string]$ParametersPath,
  [string]$Location = "eastus",
  [ValidateSet("ResourceGroup","Subscription","ManagementGroup","Tenant")]
  [string]$Scope = "ResourceGroup",
  [string]$ResourceGroupName
)
if (-not (Get-Module -ListAvailable -Name Az.Accounts)) { throw "Az.Accounts required." }
try { if (-not (Get-AzContext)) { Connect-AzAccount -UseDeviceAuthentication } } catch { Connect-AzAccount -UseDeviceAuthentication }

$bicep = (Resolve-Path $TemplatePath).Path

switch ($Scope) {
  "ResourceGroup" {
    if (-not $ResourceGroupName) { $ResourceGroupName = Read-Host "ResourceGroup name" }
    if (-not (Get-AzResourceGroup -Name $ResourceGroupName -ErrorAction SilentlyContinue)) {
      New-AzResourceGroup -Name $ResourceGroupName -Location $Location | Out-Null
    }
    $args = @{ ResourceGroupName = $ResourceGroupName; TemplateFile = $bicep; Name = ("rgdep-" + (Get-Date -Format "yyyyMMdd-HHmmss")) }
    if ($ParametersPath) { $args.TemplateParameterFile = $ParametersPath }
    New-AzResourceGroupDeployment @args
  }
  "Subscription" {
    $args = @{ Location=$Location; TemplateFile=$bicep; Name=("subdep-"+(Get-Date -Format "yyyyMMdd-HHmmss")) }
    if ($ParametersPath) { $args.TemplateParameterFile = $ParametersPath }
    New-AzDeployment @args
  }
  "ManagementGroup" {
    $mgId = Read-Host "Management Group Id"
    $args = @{ ManagementGroupId=$mgId; Location=$Location; TemplateFile=$bicep; Name=("mgdep-"+(Get-Date -Format "yyyyMMdd-HHmmss")) }
    if ($ParametersPath) { $args.TemplateParameterFile = $ParametersPath }
    New-AzManagementGroupDeployment @args
  }
  "Tenant" {
    $args = @{ Location=$Location; TemplateFile=$bicep; Name=("tendep-"+(Get-Date -Format "yyyyMMdd-HHmmss")) }
    if ($ParametersPath) { $args.TemplateParameterFile = $ParametersPath }
    New-AzTenantDeployment @args
  }
}
