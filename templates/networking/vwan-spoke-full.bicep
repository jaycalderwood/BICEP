targetScope = 'resourceGroup'
param spokeVnetName string
param addressSpace array = [ '10.60.0.0/16' ]
param subnets array = [
  { name: 'workload', prefix: '10.60.1.0/24' },
  { name: 'pep', prefix: '10.60.2.0/24' }
]
param virtualHubId string
param storageAccountId string // sample PE target
param location string = resourceGroup().location

resource vnet 'Microsoft.Network/virtualNetworks@2024-03-01' = {
  name: spokeVnetName
  location: location
  properties: {
    addressSpace: { addressPrefixes: addressSpace }
    subnets: [ for s in subnets: { name: s.name, properties: { addressPrefix: s.prefix } } ]
  }
}

resource rt 'Microsoft.Network/routeTables@2024-03-01' = {
  name: '${spokeVnetName}-rt'
  location: location
  properties: { }
}

resource rtAssoc 'Microsoft.Network/virtualNetworks/subnets@2024-03-01' = [for s in subnets: {
  name: '${spokeVnetName}/${s.name}'
  properties: { addressPrefix: s.prefix, routeTable: { id: rt.id } }
}]

module pep '../networking/private-endpoint.bicep' = {
  name: 'pep-storage'
  params: { name: 'pep-storage', subnetId: resourceId('Microsoft.Network/virtualNetworks/subnets', spokeVnetName, 'pep'), privateLinkResourceId: storageAccountId, groupIds: [ 'blob' ] }
}

resource conn 'Microsoft.Network/virtualHubs/hubVirtualNetworkConnections@2024-03-01' = {
  name: '${last(split(virtualHubId, '/'))}/${spokeVnetName}'
  properties: {
    remoteVirtualNetwork: { id: vnet.id }
    internetSecurityEnabled: true
    routingConfiguration: {
      associatedRouteTable: { id: '${virtualHubId}/hubRouteTables/defaultRouteTable' }
      propagatedRouteTables: { ids: [ { id: '${virtualHubId}/hubRouteTables/defaultRouteTable' } ], labels: [] }
    }
  }
}

output vnetId string = vnet.id
