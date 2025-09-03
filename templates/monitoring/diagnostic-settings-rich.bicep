targetScope = 'resourceGroup'
@description('Resource IDs to attach diagnostic settings to')
param targetResourceIds array
param logAnalyticsId string
param storageAccountId string
param eventHubAuthRuleId string
param eventHubName string = 'logs'

resource diag 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [for (id, i) in targetResourceIds: {
  name: 'diag-${i}'
  scope: resource(id, '2021-01-01')
  properties: {
    workspaceId: logAnalyticsId
    storageAccountId: storageAccountId
    eventHubAuthorizationRuleId: eventHubAuthRuleId
    eventHubName: eventHubName
    metrics: [ { category: 'AllMetrics', enabled: true, retentionPolicy: { days: 0, enabled: false } } ]
    logs: [
      { category: 'AuditEvent', enabled: true, retentionPolicy: { days: 0, enabled: false } }
      { category: 'Administrative', enabled: true, retentionPolicy: { days: 0, enabled: false } }
      { category: 'Security', enabled: true, retentionPolicy: { days: 0, enabled: false } }
      { category: 'ResourceHealth', enabled: true, retentionPolicy: { days: 0, enabled: false } }
    ]
  }
}]
output count int = length(diag)
