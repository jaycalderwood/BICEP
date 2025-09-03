targetScope = 'resourceGroup'
param name string
@allowed(['standard','premium']) param skuName string = 'standard'
param enableRbacAuthorization bool = true
resource kv 'Microsoft.KeyVault/vaults@2023-07-01' = { name:name, location:resourceGroup().location, properties:{ enableRbacAuthorization: enableRbacAuthorization, tenantId: subscription().tenantId, sku:{family:'A',name:skuName}, enablePurgeProtection:true, enableSoftDelete:true } }
output id string = kv.id
