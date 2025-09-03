targetScope = 'resourceGroup'
param accountName string
param databaseName string = 'appdb'
param containers array = [
  { name: 'items', partitionKey: '/pk', maxRU: 4000 },
  { name: 'events', partitionKey: '/type', maxRU: 4000 }
]
param roleDefinitionName string = 'AppDataReader'
param roleDefinitionDataActions array = [
  'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers/items/read',
  'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers/executeQuery/execute/action'
]
param principalId string

resource acct 'Microsoft.DocumentDB/databaseAccounts@2024-05-15-preview' existing = { name: accountName }

resource db 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases@2024-05-15-preview' = {
  name: '${accountName}/${databaseName}'
  properties: { resource: { id: databaseName }, options: { autoscaleSettings: { maxThroughput: 4000 } } }
}

resource cols 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers@2024-05-15-preview' = [for c in containers: {
  name: '${accountName}/${databaseName}/${c.name}'
  properties: { resource: { id: c.name, partitionKey: { paths: [c.partitionKey], kind: 'Hash' } }, options: { autoscaleSettings: { maxThroughput: c.maxRU } } }
}]

resource roleDef 'Microsoft.DocumentDB/databaseAccounts/sqlRoleDefinitions@2024-05-15-preview' = {
  name: '${accountName}/${roleDefinitionName}'
  properties: {
    roleName: roleDefinitionName
    type: 'CustomRole'
    dataActions: roleDefinitionDataActions
    assignableScopes: [ acct.id ]
  }
}

resource roleAssign 'Microsoft.DocumentDB/databaseAccounts/sqlRoleAssignments@2024-05-15-preview' = {
  name: '${accountName}/${guid(principalId, roleDef.name)}'
  properties: {
    principalId: principalId
    scope: db.id
    roleDefinitionId: roleDef.id
  }
}
