targetScope = 'resourceGroup'
param name string
@allowed(['PerGB2018']) param sku string = 'PerGB2018'
resource la 'Microsoft.OperationalInsights/workspaces@2022-10-01' = { name:name, location:resourceGroup().location, properties:{ features:{ enableLogAccessUsingOnlyResourcePermissions:true }, sku:{ name:sku }, retentionInDays:30 } }
output id string = la.id
