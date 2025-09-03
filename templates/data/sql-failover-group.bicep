targetScope = 'resourceGroup'
param primaryServerName string
param secondaryServerId string
param dbName string = 'fgdb'
param failoverGroupName string = 'sqllogical-fog'
param readWriteFailoverPolicy string = 'Automatic'
resource db 'Microsoft.Sql/servers/databases@2023-05-01-preview' existing = { name: '${primaryServerName}/${dbName}' }
resource fog 'Microsoft.Sql/servers/failoverGroups@2023-05-01-preview' = {
  name: '${primaryServerName}/${failoverGroupName}'
  properties: {
    readWriteEndpoint: { failoverPolicy: readWriteFailoverPolicy, failoverWithDataLossGracePeriodMinutes: 60 }
    readOnlyEndpoint: { failoverPolicy: 'Enabled' }
    partnerServers: [ { id: secondaryServerId } ]
    databases: [ db.id ]
  }
}
output id string = fog.id
