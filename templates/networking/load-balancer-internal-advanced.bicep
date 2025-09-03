targetScope = 'resourceGroup'
param name string
param vnetName string
param subnetName string
param backendPools array = ['web', 'api']
param natRules array = [
  { name: 'ssh1', frontendPort: 50001, backendPort: 22, protocol: 'Tcp' }
  { name: 'ssh2', frontendPort: 50002, backendPort: 22, protocol: 'Tcp' }
]

resource lb 'Microsoft.Network/loadBalancers@2024-03-01' = {
  name: name
  location: resourceGroup().location
  sku: { name: 'Standard' }
  properties: {
    frontendIPConfigurations: [
      {
        name: 'fe'
        properties: {
          subnet: {
            id: resourceId('Microsoft.Network/virtualNetworks/subnets', vnetName, subnetName)
          }
          privateIPAddressVersion: 'IPv4'
        }
      }
    ]
    backendAddressPools: [for p in backendPools: { name: 'bepool-${p}' } ]
    inboundNatRules: [for r in natRules: {
      name: r.name
      properties: {
        frontendIPConfiguration: { id: lb.properties.frontendIPConfigurations[0].id }
        protocol: r.protocol
        frontendPort: r.frontendPort
        backendPort: r.backendPort
        enableFloatingIP: false
        idleTimeoutInMinutes: 4
      }
    }]
  }
}

output id string = lb.id
