targetScope = 'resourceGroup'
param name string
param subnetId string
param natGatewayId string
param kubernetesVersion string = '1.29.7'

resource routeTable 'Microsoft.Network/routeTables@2024-03-01' = {
  name: '${name}-aks-rt'
  location: resourceGroup().location
  properties: {
    routes: [
      { name: 'to-internet', properties: { addressPrefix: '0.0.0.0/0', nextHopType: 'Internet' } }
    ]
  }
}

resource natAssoc 'Microsoft.Network/subnets@2024-03-01' = {
  name: last(split(subnetId,'/virtualNetworks/'))
  scope: resourceGroup(last(split(subnetId,'/subscriptions/')), last(split(subnetId,'/resourceGroups/')))
  properties: {
    natGateway: { id: natGatewayId }
    routeTable: { id: routeTable.id }
  }
}

resource aks 'Microsoft.ContainerService/managedClusters@2024-05-01' = {
  name: name
  location: resourceGroup().location
  properties: {
    dnsPrefix: toLower(name)
    kubernetesVersion: kubernetesVersion
    networkProfile: { networkPlugin: 'azure', outboundType: 'userDefinedRouting' }
    identity: { type: 'SystemAssigned' }
    agentPoolProfiles: [ { name: 'sys', mode:'System', vmSize:'Standard_D4s_v5', count:3, type:'VirtualMachineScaleSets', vnetSubnetID: subnetId, osType:'Linux' } ]
    enableRBAC: true
  }
  dependsOn: [ natAssoc ]
}

output clusterId string = aks.id
