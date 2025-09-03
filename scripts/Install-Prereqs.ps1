[CmdletBinding()]
param([switch]$Force)

if ($PSVersionTable.PSVersion.Major -lt 7) {
  Write-Warning "PowerShell 7+ recommended. Current: $($PSVersionTable.PSVersion)"
}
try {
  if (-not (Get-Module -ListAvailable -Name Az.Accounts)) {
    Install-Module Az -Scope CurrentUser -Repository PSGallery -Force:$Force -AllowClobber
  } else {
    Update-Module Az -Force:$Force -ErrorAction SilentlyContinue
  }
} catch {
  Write-Warning "Az module install/update failed: $($_.Exception.Message)"
}
try {
  $az = Get-Command az -ErrorAction SilentlyContinue
  if ($az) { az bicep install; az bicep upgrade; az bicep version }
  else { Write-Warning "Azure CLI not found. Install from https://aka.ms/installazurecli" }
} catch {
  Write-Warning "Bicep CLI install/upgrade failed: $($_.Exception.Message)"
}
