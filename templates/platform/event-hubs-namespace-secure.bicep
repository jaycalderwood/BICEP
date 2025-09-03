targetScope = 'resourceGroup'
param name string
param subnetId string
param allowedIps array = [ '10.0.0.0/8' ]
param location string = resourceGroup().location

resource ns 'Microsoft.EventHub/namespaces@2024-01-01' = {
  name: name
  location: location
  sku: { name: 'Standard', tier: 'Standard' }
  properties: {
    publicNetworkAccess: 'Disabled'
    isKafkaEnabled: true
    networkRuleSets: {
      defaultAction: 'Deny'
      ipRules: [ for ip in allowedIps: { ipMask: ip, action: 'Allow' } ]
    }
  }
}

module pep '../networking/private-endpoint.bicep' = {
  name: '${name}-pep'
  params: { name: '${name}-pep', subnetId: subnetId, privateLinkResourceId: ns.id, groupIds: [ 'namespace' ] }
}

output namespaceId string = ns.id
