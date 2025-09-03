targetScope = 'resourceGroup'
param name string
param vnetName string
param gatewaySubnetPrefix string = '10.20.253.0/27'
param sku string = 'ErGw2AZ'
param location string = resourceGroup().location
resource gwSubnet 'Microsoft.Network/virtualNetworks/subnets@2024-03-01' = { name: '${vnetName}/GatewaySubnet', properties:{ addressPrefix: gatewaySubnetPrefix } }
resource gw 'Microsoft.Network/virtualNetworkGateways@2024-03-01' = { name:name, location:location, properties:{ gatewayType:'ExpressRoute', vpnType:'RouteBased', sku:{name:sku,tier:sku}, ipConfigurations:[{ name:'gw-ip', properties:{ subnet:{ id: gwSubnet.id } } }] } }
output id string = gw.id
