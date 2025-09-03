targetScope = 'resourceGroup'
param name string
param location string = resourceGroup().location
param subnetId string
param kubernetesVersion string = '1.29.7'
resource aks 'Microsoft.ContainerService/managedClusters@2024-05-01' = {
  name: name
  location: location
  properties: {
    kubernetesVersion: kubernetesVersion
    dnsPrefix: toLower(name)
    apiServerAccessProfile: { enablePrivateCluster: true }
    networkProfile: { networkPlugin:'azure', serviceCidr:'10.210.0.0/16', dnsServiceIP:'10.210.0.10', podCidr:'10.211.0.0/16', outboundType:'userDefinedRouting' }
    identity: { type:'SystemAssigned' }
    agentPoolProfiles: [ { name:'systempool', mode:'System', vmSize:'Standard_D4s_v5', count:3, type:'VirtualMachineScaleSets', vnetSubnetID: subnetId, osType:'Linux' } ]
    enableRBAC: true
  }
}
output clusterId string = aks.id
