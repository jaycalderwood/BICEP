targetScope = 'resourceGroup'
param accountName string
param location string = resourceGroup().location
param vnetSubnetId string
param databaseName string = 'appdb'
param containerName string = 'items'
param autoscaleMaxThroughput int = 4000

resource acct 'Microsoft.DocumentDB/databaseAccounts@2024-05-15-preview' = {
  name: accountName
  location: location
  kind: 'GlobalDocumentDB'
  properties: {
    databaseAccountOfferType: 'Standard'
    isVirtualNetworkFilterEnabled: true
    ipRules: []
    virtualNetworkRules: [ { id: vnetSubnetId } ]
    publicNetworkAccess: 'Disabled'
    locations: [ { locationName: location, failoverPriority: 0 } ]
    disableKeyBasedMetadataWriteAccess: false
    enableFreeTier: false
  }
}

resource db 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases@2024-05-15-preview' = {
  name: '${accountName}/${databaseName}'
  properties: { resource: { id: databaseName }, options: { autoscaleSettings: { maxThroughput: autoscaleMaxThroughput } } }
}

resource coll 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers@2024-05-15-preview' = {
  name: '${accountName}/${databaseName}/${containerName}'
  properties: { resource: { id: containerName, partitionKey: { paths: ['/pk'], kind: 'Hash' } }, options: {} }
}

module pep '../networking/private-endpoint.bicep' = {
  name: '${accountName}-pep'
  params: {
    name: '${accountName}-pep'
    subnetId: vnetSubnetId
    privateLinkResourceId: acct.id
    groupIds: [ 'Sql' ]
  }
}

output accountId string = acct.id
