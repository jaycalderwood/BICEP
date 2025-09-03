[CmdletBinding()]
param(
  [Parameter(Mandatory)][string]$Version,
  [Parameter()][string]$WrappersRoot = (Join-Path $PSScriptRoot ".." "templates" "wrappers" "avm")
)
if (-not (Test-Path $WrappersRoot)) { throw "Wrappers root not found: $WrappersRoot" }
Get-ChildItem -Path $WrappersRoot -Filter *.bicep -Recurse | ForEach-Object {
  $content = Get-Content -Path $_.FullName -Raw
  $new = $content -replace "(:)\d+\.\d+\.\d+(')", ('$1' + $Version + $2))
  if ($new -ne $content) {
    Set-Content -Path $_.FullName -Value $new -Encoding utf8
    Write-Host "Updated version in: $($_.Name)"
  } else {
    # Fallback: insert version after placeholder 0.0.0
    $new2 = $content -replace ":0\.0\.0'", (':' + $Version + "'")
    if ($new2 -ne $content) {
      Set-Content -Path $_.FullName -Value $new2 -Encoding utf8
      Write-Host "Inserted version in: $($_.Name)"
    }
  }
}
