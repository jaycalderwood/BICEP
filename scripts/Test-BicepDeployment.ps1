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
    Test-AzResourceGroupDeployment -ResourceGroupName $ResourceGroupName -TemplateFile $bicep -TemplateParameterFile $ParametersPath -WhatIf -WhatIfResultFormat FullResourcePayloads
  }
  "Subscription" {
    Test-AzDeployment -Location $Location -TemplateFile $bicep -TemplateParameterFile $ParametersPath -WhatIf -WhatIfResultFormat FullResourcePayloads
  }
  "ManagementGroup" {
    $mgId = Read-Host "Management Group Id"
    Test-AzManagementGroupDeployment -ManagementGroupId $mgId -Location $Location -TemplateFile $bicep -TemplateParameterFile $ParametersPath -WhatIf -WhatIfResultFormat FullResourcePayloads
  }
  "Tenant" {
    Test-AzTenantDeployment -Location $Location -TemplateFile $bicep -TemplateParameterFile $ParametersPath -WhatIf -WhatIfResultFormat FullResourcePayloads
  }
}
