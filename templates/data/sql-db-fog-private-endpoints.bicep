targetScope = 'resourceGroup'
param primaryServerName string
param secondaryServerId string
param dbName string = 'appdb'
param subnetId string

resource db 'Microsoft.Sql/servers/databases@2023-05-01-preview' = { name: '${primaryServerName}/${dbName}' }

resource fog 'Microsoft.Sql/servers/failoverGroups@2023-05-01-preview' = {
  name: '${primaryServerName}/fog-appdb'
  properties: {
    readWriteEndpoint: { failoverPolicy: 'Automatic', failoverWithDataLossGracePeriodMinutes: 60 }
    readOnlyEndpoint: { failoverPolicy: 'Enabled' }
    partnerServers: [ { id: secondaryServerId } ]
    databases: [ db.id ]
  }
}

module pePrimary '../networking/private-endpoint.bicep' = {
  name: 'pe-sql-primary'
  params: { name: 'pe-sql-primary', subnetId: subnetId, privateLinkResourceId: resourceId('Microsoft.Sql/servers', primaryServerName), groupIds: [ 'sqlServer' ] }
}
module peSecondary '../networking/private-endpoint.bicep' = {
  name: 'pe-sql-secondary'
  params: { name: 'pe-sql-secondary', subnetId: subnetId, privateLinkResourceId: secondaryServerId, groupIds: [ 'sqlServer' ] }
}

output failoverGroupId string = fog.id
