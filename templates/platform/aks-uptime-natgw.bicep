targetScope = 'resourceGroup'
param name string
param subnetId string
param kubernetesVersion string = '1.29.7'
param managedOutboundIPCount int = 2

resource aks 'Microsoft.ContainerService/managedClusters@2024-05-01' = {
  name: name
  location: resourceGroup().location
  sku: { name: 'Paid', tier: 'Paid' } // Uptime SLA
  properties: {
    dnsPrefix: toLower(name)
    kubernetesVersion: kubernetesVersion
    networkProfile: {
      networkPlugin: 'azure'
      outboundType: 'managedNATGateway'
      natGatewayProfile: { managedOutboundIPProfile: { count: managedOutboundIPCount }, idleTimeoutInMinutes: 4 }
    }
    identity: { type: 'SystemAssigned' }
    agentPoolProfiles: [ { name: 'sys', mode:'System', vmSize:'Standard_D4s_v5', count:3, type:'VirtualMachineScaleSets', vnetSubnetID: subnetId, osType:'Linux' } ]
    enableRBAC: true
  }
}
output clusterId string = aks.id
