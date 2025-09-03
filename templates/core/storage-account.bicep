targetScope = 'resourceGroup'
@minLength(3) @maxLength(24) param name string
param location string = resourceGroup().location
@allowed(['Standard_LRS','Standard_GRS','Standard_ZRS','Standard_GZRS']) param sku string = 'Standard_LRS'
param kind string = 'StorageV2'
resource sa 'Microsoft.Storage/storageAccounts@2023-05-01' = { name: name, location: location, sku:{name:sku}, kind: kind, properties:{ allowBlobPublicAccess:false, minimumTlsVersion:'TLS1_2', supportsHttpsTrafficOnly:true } }
output id string = sa.id
