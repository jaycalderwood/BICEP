targetScope = 'resourceGroup'
param name string
param subnetId string
param privateLinkResourceId string
param groupIds array
resource pep 'Microsoft.Network/privateEndpoints@2024-03-01' = {
  name: name
  location: resourceGroup().location
  properties: {
    subnet: { id: subnetId }
    privateLinkServiceConnections: [ { name: '${name}-conn', properties: { privateLinkServiceId: privateLinkResourceId, groupIds: groupIds, requestMessage:'Private endpoint from Bicep Library' } } ]
  }
}
output id string = pep.id
