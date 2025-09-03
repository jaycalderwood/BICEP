targetScope = 'resourceGroup'
param workspaceName string
resource la 'Microsoft.OperationalInsights/workspaces@2022-10-01' existing = { name: workspaceName }
resource solution 'Microsoft.OperationsManagement/solutions@2015-11-01-preview' = {
  name: 'SecurityInsights(${workspaceName})'
  location: la.location
  properties: { workspaceResourceId: la.id, containedResources: [] }
  plan: { name: 'SecurityInsights(${workspaceName})', product: 'OMSGallery/SecurityInsights', publisher: 'Microsoft', promotionCode: '' }
}
output solutionId string = solution.id
