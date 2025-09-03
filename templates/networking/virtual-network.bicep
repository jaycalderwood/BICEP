targetScope = 'resourceGroup'
param name string
param addressPrefixes array = [ '10.10.0.0/16' ]
param subnets array = [ { name:'default', addressPrefix:'10.10.1.0/24' } ]
resource vnet 'Microsoft.Network/virtualNetworks@2024-03-01' = {
  name: name
  location: resourceGroup().location
  properties: {
    addressSpace: { addressPrefixes: addressPrefixes }
    subnets: [for s in subnets: { name: s.name, properties: { addressPrefix: s.addressPrefix } }]
  }
}
output id string = vnet.id
