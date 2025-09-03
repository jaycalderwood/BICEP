targetScope = 'resourceGroup'
param primaryManagedInstanceName string
param secondaryManagedInstanceId string
param failoverGroupName string = 'mig-fog'
param readWriteFailoverPolicy string = 'Automatic'

resource fog 'Microsoft.Sql/managedInstances/instanceFailoverGroups@2023-05-01-preview' = {
  name: '${primaryManagedInstanceName}/${failoverGroupName}'
  properties: {
    managedInstancePairs: [ { primaryManagedInstanceId: resourceId('Microsoft.Sql/managedInstances', primaryManagedInstanceName), partnerManagedInstanceId: secondaryManagedInstanceId } ]
    readWriteEndpoint: { failoverPolicy: readWriteFailoverPolicy, failoverWithDataLossGracePeriodMinutes: 60 }
    readOnlyEndpoint: { failoverPolicy: 'Enabled' }
  }
}
output id string = fog.id
