targetScope = 'resourceGroup'
param name string
param subnetId string
param hubName string = 'kafka'
param location string = resourceGroup().location

resource ns 'Microsoft.EventHub/namespaces@2024-01-01' = {
  name: name
  location: location
  sku: { name: 'Standard', tier: 'Standard' }
  properties: {
    isKafkaEnabled: true
    publicNetworkAccess: 'Disabled'
  }
}

resource hub 'Microsoft.EventHub/namespaces/eventHubs@2024-01-01' = {
  name: '${name}/${hubName}'
  properties: { messageRetentionInDays: 7, partitionCount: 2 }
}

module pep '../networking/private-endpoint.bicep' = {
  name: '${name}-pep'
  params: {
    name: '${name}-pep'
    subnetId: subnetId
    privateLinkResourceId: ns.id
    groupIds: [ 'namespace' ]
  }
}

output namespaceId string = ns.id
