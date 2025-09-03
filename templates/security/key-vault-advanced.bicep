targetScope = 'resourceGroup'
param name string
@allowed(['standard','premium']) param skuName string = 'standard'
param vnetSubnetIds array = []
param ipAllowlist array = []
param createSampleSecret bool = true
param createSampleKey bool = true
param createSampleCert bool = true

resource kv 'Microsoft.KeyVault/vaults@2023-07-01' = {
  name: name
  location: resourceGroup().location
  properties: {
    enableRbacAuthorization: true
    tenantId: subscription().tenantId
    sku: { family: 'A', name: skuName }
    enablePurgeProtection: true
    enableSoftDelete: true
    networkAcls: {
      defaultAction: 'Deny'
      bypass: 'AzureServices'
      ipRules: [for ip in ipAllowlist: { value: ip }]
      virtualNetworkRules: [for s in vnetSubnetIds: { id: s }]
    }
  }
}

resource secret 'Microsoft.KeyVault/vaults/secrets@2023-07-01' = if (createSampleSecret) {
  name: '${name}/sample-secret'
  properties: { value: 'hello' }
}
resource key 'Microsoft.KeyVault/vaults/keys@2023-07-01' = if (createSampleKey) {
  name: '${name}/sample-key'
  properties: { kty: 'RSA', keySize: 2048 }
}
resource cert 'Microsoft.KeyVault/vaults/certificates@2023-07-01' = if (createSampleCert) {
  name: '${name}/sample-cert'
  properties: { certificatePolicy: { keyProperties: { exportable: true, keyType: 'RSA', keySize: 2048, reuseKey: true }, secretProperties: { contentType: 'application/x-pkcs12' }, x509CertificateProperties: { subject: 'CN=example.com', validityInMonths: 12 } } }
}

output id string = kv.id
