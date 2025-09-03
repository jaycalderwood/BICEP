targetScope = 'resourceGroup'
param name string
param location string = resourceGroup().location
param skuTier string = 'Premium' // Standard|Premium
param skuFamily string = 'MeteredData' // MeteredData|UnlimitedData
param bandwidthInMbps int = 500
param peeringLocation string
param primaryPeerAddressPrefix string = '192.168.1.0/30'
param secondaryPeerAddressPrefix string = '192.168.2.0/30'
param peerASN int = 65010
param vlanId int = 200

resource circuit 'Microsoft.Network/expressRouteCircuits@2024-03-01' = {
  name: name
  location: location
  sku: { name: '${skuTier}_${skuFamily}', tier: skuTier, family: skuFamily }
  properties: { allowGlobalReach: false, allowClassicOperations: false, authorizations: [] , serviceProviderProperties: { serviceProviderName: 'Equinix', peeringLocation: peeringLocation, bandwidthInMbps: bandwidthInMbps } }
}

resource privatePeering 'Microsoft.Network/expressRouteCircuits/peerings@2024-03-01' = {
  name: '${name}/AzurePrivatePeering'
  properties: {
    peeringType: 'AzurePrivatePeering'
    peerASN: peerASN
    primaryPeerAddressPrefix: primaryPeerAddressPrefix
    secondaryPeerAddressPrefix: secondaryPeerAddressPrefix
    vlanId: vlanId
    microsoftPeeringConfig: null
  }
}

output circuitId string = circuit.id
