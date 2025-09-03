targetScope = 'resourceGroup'
param accountName string
param locations array = [ { name: resourceGroup().location, priority: 0, isZoneRedundant: true }, { name: 'westus2', priority: 1, isZoneRedundant: true } ]
param consistency string = 'Session'
param enableFreeTier bool = false

resource acct 'Microsoft.DocumentDB/databaseAccounts@2024-05-15-preview' = {
  name: accountName
  location: resourceGroup().location
  kind: 'GlobalDocumentDB'
  properties: {
    databaseAccountOfferType: 'Standard'
    locations: [for l in locations: { locationName: l.name, failoverPriority: l.priority, isZoneRedundant: l.isZoneRedundant }]
    enableAutomaticFailover: true
    enableMultipleWriteLocations: true
    publicNetworkAccess: 'Enabled'
    consistencyPolicy: { defaultConsistencyLevel: consistency }
    disableKeyBasedMetadataWriteAccess: false
    enableFreeTier: enableFreeTier
    capabilities: [ { name: 'EnableServerless' } ]
  }
}

output id string = acct.id
