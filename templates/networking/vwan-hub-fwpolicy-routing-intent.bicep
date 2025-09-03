targetScope = 'resourceGroup'
param hubName string
param location string = resourceGroup().location
param hubAddressPrefix string = '10.70.0.0/24'
param firewallPolicyName string = '${hubName}-policy'
resource vwan 'Microsoft.Network/virtualWans@2024-03-01' = { name:'${hubName}-vwan', location:location, properties:{ allowVnetToVnetTraffic:true } }
resource hub 'Microsoft.Network/virtualHubs@2024-03-01' = { name:hubName, location:location, properties:{ virtualWan:{ id:vwan.id }, addressPrefix:hubAddressPrefix, sku:'Standard' } }
resource pol 'Microsoft.Network/firewallPolicies@2024-03-01' = { name:firewallPolicyName, location:location }
resource azfw 'Microsoft.Network/azureFirewalls@2024-03-01' = { name:'${hubName}-azfw', location:location, sku:{name:'AZFW_Hub', tier:'Standard'}, properties:{ hubIPAddresses:{}, firewallPolicy:{ id: pol.id }, virtualHub:{ id: hub.id } } }
resource ri 'Microsoft.Network/virtualHubs/routingIntent@2024-03-01' = { name:'${hub.name}/routingIntent', properties:{ routingPolicies:[ { name:'InternetSecurity', destinations:['InternetTraffic'], nextHop:azfw.id }, { name:'PrivateTraffic', destinations:['PrivateTraffic'], nextHop:azfw.id } ] }, dependsOn:[ azfw ] }
output hubId string = hub.id
output firewallId string = azfw.id
