targetScope = 'resourceGroup'
param uamiName string
param targetResourceId string // resource ID that pods should access
param roleDefinitionId string = '/providers/Microsoft.Authorization/roleDefinitions/b24988ac-6180-42a0-ab88-20f7382dd24c' // Contributor by default
param aksOidcIssuerUrl string // e.g., https://eastus.oic.prod-aks.azure.com/xxx
param k8sNamespace string = 'default'
param k8sServiceAccount string = 'workload-identity-sa'

resource uami 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = {
  name: uamiName
  location: resourceGroup().location
}

resource ra 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(targetResourceId, uami.properties.principalId, roleDefinitionId)
  scope: resource(targetResourceId, '2021-01-01')
  properties: {
    principalId: uami.properties.principalId
    roleDefinitionId: roleDefinitionId
  }
}

resource fed 'Microsoft.ManagedIdentity/userAssignedIdentities/federatedIdentityCredentials@2023-01-31' = {
  name: '${uami.name}/${k8sNamespace}-${k8sServiceAccount}'
  properties: {
    audiences: ['api://AzureADTokenExchange']
    issuer: aksOidcIssuerUrl
    subject: 'system:serviceaccount:' + k8sNamespace + ':' + k8sServiceAccount
  }
}

output clientId string = uami.properties.clientId
output principalId string = uami.properties.principalId
