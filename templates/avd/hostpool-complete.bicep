targetScope = 'resourceGroup'
param hostPoolName string
param workspaceName string
param preferredAppGroupType string = 'Desktop'
resource hp 'Microsoft.DesktopVirtualization/hostPools@2024-04-03' = { name: hostPoolName, location:resourceGroup().location, properties:{ hostPoolType:'Pooled', loadBalancerType:'BreadthFirst', preferredAppGroupType: preferredAppGroupType, maximumSessionsAllowed:16 } }
resource ag 'Microsoft.DesktopVirtualization/applicationGroups@2024-04-03' = { name:'${hostPoolName}-ag', location:resourceGroup().location, properties:{ hostPoolArmPath: hp.id, type: preferredAppGroupType } }
resource ws 'Microsoft.DesktopVirtualization/workspaces@2024-04-03' = { name: workspaceName, location:resourceGroup().location }
resource assoc 'Microsoft.DesktopVirtualization/workspaces/applicationGroupReferences@2024-04-03' = { name: '${workspaceName}/${ag.name}', dependsOn:[ ws, ag ], properties:{} }
output hostPoolId string = hp.id
output appGroupId string = ag.id
output workspaceId string = ws.id
