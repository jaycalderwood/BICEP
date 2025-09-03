targetScope = 'resourceGroup'
param subnetId string
@description('Optional resource IDs to create PEs for')
param keyVaultId string = ''
param storageAccountId string = ''
param sqlServerId string = ''
param appServiceId string = ''
param vnetId string

var zones = [
  { name: 'privatelink.vaultcore.azure.net', group: 'vault' }
  { name: 'privatelink.blob.core.windows.net', group: 'blob' }
  { name: 'privatelink.file.core.windows.net', group: 'file' }
  { name: 'privatelink.queue.core.windows.net', group: 'queue' }
  { name: 'privatelink.table.core.windows.net', group: 'table' }
  { name: 'privatelink.database.windows.net', group: 'sqlServer' }
  { name: 'privatelink.azurewebsites.net', group: 'sites' }
]

resource vnet 'Microsoft.Network/virtualNetworks@2024-03-01' existing = { name: last(split(vnetId,'/virtualNetworks/')) }

resource pz 'Microsoft.Network/privateDnsZones@2020-06-01' = [for z in zones: {
  name: z.name
}]
resource link 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = [for (z, i) in zones: {
  name: '${z.name}/${last(split(vnetId, '/'))}'
  properties: { virtualNetwork: { id: vnetId }, registrationEnabled: false }
}]

module peKv './private-endpoint.bicep' = if (!empty(keyVaultId)) {
  name: 'pep-kv'
  params: { name: 'pep-kv', subnetId: subnetId, privateLinkResourceId: keyVaultId, groupIds: [ 'vault' ] }
}
module peSaBlob './private-endpoint.bicep' = if (!empty(storageAccountId)) {
  name: 'pep-sa-blob'
  params: { name: 'pep-sa-blob', subnetId: subnetId, privateLinkResourceId: storageAccountId, groupIds: [ 'blob' ] }
}
module peSql './private-endpoint.bicep' = if (!empty(sqlServerId)) {
  name: 'pep-sql'
  params: { name: 'pep-sql', subnetId: subnetId, privateLinkResourceId: sqlServerId, groupIds: [ 'sqlServer' ] }
}
module peApp './private-endpoint.bicep' = if (!empty(appServiceId)) {
  name: 'pep-app'
  params: { name: 'pep-app', subnetId: subnetId, privateLinkResourceId: appServiceId, groupIds: [ 'sites' ] }
}

output dnsZones array = [for z in zones: z.name ]
