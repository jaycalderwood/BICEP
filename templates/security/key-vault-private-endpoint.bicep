targetScope = 'resourceGroup'
param keyVaultName string
param subnetId string
resource kv 'Microsoft.KeyVault/vaults@2023-07-01' existing = { name: keyVaultName }
module pep '../networking/private-endpoint.bicep' = {
  name: '${keyVaultName}-pep'
  params: { name: '${keyVaultName}-pep', subnetId: subnetId, privateLinkResourceId: kv.id, groupIds: ['vault'] }
}
output privateEndpoint string = pep.outputs.id
