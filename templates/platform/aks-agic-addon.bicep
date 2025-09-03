targetScope = 'resourceGroup'
param name string
param subnetId string
param appGatewayId string
param kubernetesVersion string = '1.29.7'

resource aks 'Microsoft.ContainerService/managedClusters@2024-05-01' = {
  name: name
  location: resourceGroup().location
  properties: {
    dnsPrefix: toLower(name)
    kubernetesVersion: kubernetesVersion
    addonProfiles: {
      ingressApplicationGateway: {
        enabled: true
        config: {
          applicationGatewayId: appGatewayId
        }
      }
    }
    identity: { type: 'SystemAssigned' }
    networkProfile: { networkPlugin: 'azure' }
    agentPoolProfiles: [
      { name: 'sys', mode:'System', vmSize:'Standard_D4s_v5', count:3, type:'VirtualMachineScaleSets', vnetSubnetID: subnetId, osType:'Linux' }
    ]
    enableRBAC: true
  }
}
output clusterId string = aks.id
