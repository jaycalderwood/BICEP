targetScope = 'resourceGroup'
param workspaceName string
param enableAsc bool = true
param enableTi bool = true

resource la 'Microsoft.OperationalInsights/workspaces@2022-10-01' existing = { name: workspaceName }
resource asc 'Microsoft.SecurityInsights/dataConnectors@2022-11-01-preview' = if (enableAsc) {
  name: 'AzureSecurityCenter(${la.name})'
  location: la.location
  properties: {
    dataTypes: { alerts: { state: 'Enabled' } }
    kind: 'AzureSecurityCenter'
  }
  scope: la
}
resource ti 'Microsoft.SecurityInsights/dataConnectors@2022-11-01-preview' = if (enableTi) {
  name: 'ThreatIntelligence(${la.name})'
  location: la.location
  properties: {
    dataTypes: { indicators: { state: 'Enabled' } }
    kind: 'ThreatIntelligence'
  }
  scope: la
}

output enabled string = 'ASC=' + string(enableAsc) + '; TI=' + string(enableTi)
