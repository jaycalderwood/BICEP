targetScope = 'resourceGroup'
param name string
param vnetName string
param subnetName string
param hosts array // [{host:'a.example.com', kvSecretId:'https://kv/...', mode:'Prevention'}, ...]
param backendAddress string = '10.10.1.4'

resource appgw 'Microsoft.Network/applicationGateways@2024-03-01' = {
  name: name
  location: resourceGroup().location
  sku: { name: 'WAF_v2', tier: 'WAF_v2' }
  properties: {
    autoscaleConfiguration: { minCapacity: 2 }
    gatewayIPConfigurations: [ { name: 'gw', properties: { subnet: { id: resourceId('Microsoft.Network/virtualNetworks/subnets', vnetName, subnetName) } } } ]
    frontendIPConfigurations: [ { name: 'fe', properties: { privateIPAllocationMethod: 'Dynamic', subnet: { id: resourceId('Microsoft.Network/virtualNetworks/subnets', vnetName, subnetName) } } } ]
    frontendPorts: [ { name: 'https', properties: { port: 443 } } ]
    backendAddressPools: [ { name: 'bepool', properties: { backendAddresses: [ { ipAddress: backendAddress } ] } } ]
    backendHttpSettingsCollection: [ { name: 'behttps', properties: { port: 443, protocol: 'Https' } } ]
    sslCertificates: [for h in hosts: { name: 'cert-' + replace(h.host,'.','-'), properties: { keyVaultSecretId: h.kvSecretId } } ]
    httpListeners: [for h in hosts: { name: 'lst-' + replace(h.host,'.','-'), properties: { hostName: h.host, requireServerNameIndication: true, frontendIPConfiguration: { id: resourceId('Microsoft.Network/applicationGateways/frontendIPConfigurations', name, 'fe') }, frontendPort: { id: resourceId('Microsoft.Network/applicationGateways/frontendPorts', name, 'https') }, protocol: 'Https', sslCertificate: { id: resourceId('Microsoft.Network/applicationGateways/sslCertificates', name, 'cert-' + replace(h.host,'.','-')) } } } ]
    requestRoutingRules: [for h in hosts: { name: 'rule-' + replace(h.host,'.','-'), properties: { ruleType: 'Basic', httpListener: { id: resourceId('Microsoft.Network/applicationGateways/httpListeners', name, 'lst-' + replace(h.host,'.','-')) }, backendAddressPool: { id: resourceId('Microsoft.Network/applicationGateways/backendAddressPools', name, 'bepool') }, backendHttpSettings: { id: resourceId('Microsoft.Network/applicationGateways/backendHttpSettingsCollection', name, 'behttps') } } } ]
  }
}

resource wafPolicies 'Microsoft.Network/ApplicationGatewayWebApplicationFirewallPolicies@2024-03-01' = [for h in hosts: {
  name: '${name}-waf-' + replace(h.host,'.','-')
  location: resourceGroup().location
  properties: {
    policySettings: { enabledState: 'Enabled', mode: h.mode }
    managedRules: { managedRuleSets: [ { ruleSetType: 'OWASP', ruleSetVersion: '3.2' } ] }
  }
}]

resource listenersUpdate 'Microsoft.Network/applicationGateways@2024-03-01' = {
  name: appgw.name
  properties: {
    httpListeners: [for (h, i) in hosts: {
      name: 'lst-' + replace(h.host,'.','-')
      properties: {
        hostName: h.host
        requireServerNameIndication: true
        frontendIPConfiguration: { id: appgw.properties.frontendIPConfigurations[0].id }
        frontendPort: { id: appgw.properties.frontendPorts[0].id }
        protocol: 'Https'
        sslCertificate: { id: appgw.properties.sslCertificates[i].id }
        firewallPolicy: { id: wafPolicies[i].id }
      }
    }]
  }
  dependsOn: [ appgw, wafPolicies ]
}

output appGatewayId string = appgw.id
