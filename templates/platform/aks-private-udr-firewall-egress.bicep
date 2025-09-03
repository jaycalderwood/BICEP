targetScope = 'resourceGroup'
param name string
param subnetId string
param firewallPrivateIp string
param kubernetesVersion string = '1.29.7'

// Parse RG/subscription from subnetId for association
function subId(resourceId string) string => last(split(resourceId,'/subscriptions/'))
function rgName(resourceId string) string => last(split(resourceId,'/resourceGroups/'))
function subResName(resourceId string) string => last(split(resourceId,'/virtualNetworks/'))

resource rt 'Microsoft.Network/routeTables@2024-03-01' = {
  name: '${name}-aks-rt'
  location: resourceGroup().location
  properties: {
    routes: [
      { name: 'default-to-fw', properties: { addressPrefix: '0.0.0.0/0', nextHopType: 'VirtualAppliance', nextHopIpAddress: firewallPrivateIp } }
    ]
  }
}

resource subnetAssoc 'Microsoft.Network/subnets@2024-03-01' = {
  name: subResName(subnetId)
  scope: resourceGroup(subId(subnetId), rgName(subnetId))
  properties: {
    routeTable: { id: rt.id }
  }
}

resource aks 'Microsoft.ContainerService/managedClusters@2024-05-01' = {
  name: name
  location: resourceGroup().location
  properties: {
    apiServerAccessProfile: { enablePrivateCluster: true }
    dnsPrefix: toLower(name)
    kubernetesVersion: kubernetesVersion
    networkProfile: { networkPlugin: 'azure', outboundType: 'userDefinedRouting' }
    identity: { type: 'SystemAssigned' }
    agentPoolProfiles: [
      { name: 'sys', mode:'System', vmSize:'Standard_D4s_v5', count:3, type:'VirtualMachineScaleSets', vnetSubnetID: subnetId, osType:'Linux' }
    ]
    enableRBAC: true
  }
  dependsOn: [ subnetAssoc ]
}

output clusterId string = aks.id
