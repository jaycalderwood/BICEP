targetScope = 'resourceGroup'
param name string
@allowed(['premium']) param skuName string = 'premium' // BYOK requires premium/HSM
param createHsmKey bool = true
param keyName string = 'cmk-hsm'
param keySize int = 2048

resource kv 'Microsoft.KeyVault/vaults@2023-07-01' = {
  name: name
  location: resourceGroup().location
  properties: {
    enableRbacAuthorization: true
    tenantId: subscription().tenantId
    sku: { family: 'A', name: skuName }
    enablePurgeProtection: true
    enableSoftDelete: true
    // No accessPolicies when RBAC-only
  }
}

// Create an HSM-backed key (RSA-HSM). For true BYOK, import key material with proper attributes.
resource key 'Microsoft.KeyVault/vaults/keys@2023-07-01' = if (createHsmKey) {
  name: '${name}/${keyName}'
  properties: { kty: 'RSA-HSM', keySize: keySize, attributes: { enabled: true } }
}

output vaultId string = kv.id
