targetScope = 'resourceGroup'
param name string
param vnetName string
param subnetName string
param location string = resourceGroup().location
param publicIpName string = '${name}-pip'
param backendAddress string = '10.10.1.4'
param backendPort int = 80
resource pip 'Microsoft.Network/publicIPAddresses@2024-03-01' = { name: publicIpName, location: location, sku:{name:'Standard'}, properties:{ publicIPAllocationMethod:'Static' } }
resource appgw 'Microsoft.Network/applicationGateways@2024-03-01' = {
  name: name
  location: location
  sku: { name: 'WAF_v2', tier: 'WAF_v2' }
  properties: {
    autoscaleConfiguration: { minCapacity: 1 }
    gatewayIPConfigurations: [ { name: 'gw-ipconfig', properties: { subnet: { id: resourceId('Microsoft.Network/virtualNetworks/subnets', vnetName, subnetName) } } } ]
    frontendIPConfigurations: [ { name: 'feip', properties: { publicIPAddress: { id: pip.id } } } ]
    frontendPorts: [ { name: 'feport', properties: { port: 80 } } ]
    backendAddressPools: [ { name: 'bepool', properties: { backendAddresses: [ { ipAddress: backendAddress } ] } } ]
    backendHttpSettingsCollection: [ { name: 'behttp', properties: { port: backendPort, protocol: 'Http' } } ]
    httpListeners: [ { name: 'listener', properties: { frontendIPConfiguration: { id: appgw.properties.frontendIPConfigurations[0].id }, frontendPort: { id: appgw.properties.frontendPorts[0].id }, protocol: 'Http' } } ]
    requestRoutingRules: [ { name: 'rule1', properties: { ruleType: 'Basic', httpListener: { id: appgw.properties.httpListeners[0].id }, backendAddressPool: { id: appgw.properties.backendAddressPools[0].id }, backendHttpSettings: { id: appgw.properties.backendHttpSettingsCollection[0].id } } } ]
    webApplicationFirewallConfiguration: { enabled: true, firewallMode: 'Prevention' }
  }
}
output id string = appgw.id
