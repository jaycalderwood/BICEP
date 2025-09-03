targetScope = 'resourceGroup'
param name string
resource uami 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = { name:name, location:resourceGroup().location }
output principalId string = uami.properties.principalId
output clientId string = uami.properties.clientId
