targetScope = 'resourceGroup'
param name string
param vnetName string
param subnetName string
param hostBlue string
param hostGreen string
param kvSecretIdBlue string
param kvSecretIdGreen string
param blueBackendIps array = [ '10.20.1.10' ]
param greenBackendIps array = [ '10.20.2.10' ]

resource polBlue 'Microsoft.Network/ApplicationGatewayWebApplicationFirewallPolicies@2024-03-01' = {
  name: '${name}-waf-blue'
  location: resourceGroup().location
  properties: {
    policySettings: { enabledState: 'Enabled', mode: 'Prevention' }
    managedRules: { managedRuleSets: [ { ruleSetType: 'OWASP', ruleSetVersion: '3.2' } ] }
  }
}

resource polGreen 'Microsoft.Network/ApplicationGatewayWebApplicationFirewallPolicies@2024-03-01' = {
  name: '${name}-waf-green'
  location: resourceGroup().location
  properties: {
    policySettings: { enabledState: 'Enabled', mode: 'Detection' }
    managedRules: { managedRuleSets: [ { ruleSetType: 'OWASP', ruleSetVersion: '3.2' } ] }
  }
}

resource appgw 'Microsoft.Network/applicationGateways@2024-03-01' = {
  name: name
  location: resourceGroup().location
  sku: { name: 'WAF_v2', tier: 'WAF_v2' }
  properties: {
    autoscaleConfiguration: { minCapacity: 2 }
    gatewayIPConfigurations: [ { name: 'gw', properties: { subnet: { id: resourceId('Microsoft.Network/virtualNetworks/subnets', vnetName, subnetName) } } } ]
    frontendIPConfigurations: [ { name: 'feip', properties: { privateIPAllocationMethod: 'Dynamic', subnet: { id: resourceId('Microsoft.Network/virtualNetworks/subnets', vnetName, subnetName) } } } ]
    frontendPorts: [ { name: 'https', properties: { port: 443 } } ]
    sslCertificates: [
      { name: 'cert-blue', properties: { keyVaultSecretId: kvSecretIdBlue } },
      { name: 'cert-green', properties: { keyVaultSecretId: kvSecretIdGreen } }
    ]
    backendAddressPools: [
      { name: 'blue', properties: { backendAddresses: [for ip in blueBackendIps: { ipAddress: ip }] } },
      { name: 'green', properties: { backendAddresses: [for ip in greenBackendIps: { ipAddress: ip }] } }
    ]
    backendHttpSettingsCollection: [
      { name: 'be-https', properties: { port: 443, protocol: 'Https', pickHostNameFromBackendAddress: false } }
    ]
    httpListeners: [
      { name: 'blue-listener', properties: { hostName: hostBlue, requireServerNameIndication: true, frontendIPConfiguration: { id: resourceId('Microsoft.Network/applicationGateways/frontendIPConfigurations', name, 'feip') }, frontendPort: { id: resourceId('Microsoft.Network/applicationGateways/frontendPorts', name, 'https') }, protocol: 'Https', sslCertificate: { id: resourceId('Microsoft.Network/applicationGateways/sslCertificates', name, 'cert-blue') }, firewallPolicy: { id: polBlue.id } } },
      { name: 'green-listener', properties: { hostName: hostGreen, requireServerNameIndication: true, frontendIPConfiguration: { id: resourceId('Microsoft.Network/applicationGateways/frontendIPConfigurations', name, 'feip') }, frontendPort: { id: resourceId('Microsoft.Network/applicationGateways/frontendPorts', name, 'https') }, protocol: 'Https', sslCertificate: { id: resourceId('Microsoft.Network/applicationGateways/sslCertificates', name, 'cert-green') }, firewallPolicy: { id: polGreen.id } } }
    ]
    urlPathMaps: [
      {
        name: 'paths'
        properties: {
          defaultBackendAddressPool: { id: resourceId('Microsoft.Network/applicationGateways/backendAddressPools', name, 'blue') }
          defaultBackendHttpSettings: { id: resourceId('Microsoft.Network/applicationGateways/backendHttpSettingsCollection', name, 'be-https') }
          pathRules: [
            { name: 'blue-app', properties: { paths: ['/blue/*'], backendAddressPool: { id: resourceId('Microsoft.Network/applicationGateways/backendAddressPools', name, 'blue') }, backendHttpSettings: { id: resourceId('Microsoft.Network/applicationGateways/backendHttpSettingsCollection', name, 'be-https') } } },
            { name: 'green-app', properties: { paths: ['/green/*'], backendAddressPool: { id: resourceId('Microsoft.Network/applicationGateways/backendAddressPools', name, 'green') }, backendHttpSettings: { id: resourceId('Microsoft.Network/applicationGateways/backendHttpSettingsCollection', name, 'be-https') } } }
          ]
        }
      }
    ]
    requestRoutingRules: [
      { name: 'rule-blue', properties: { ruleType: 'PathBasedRouting', httpListener: { id: resourceId('Microsoft.Network/applicationGateways/httpListeners', name, 'blue-listener') }, urlPathMap: { id: resourceId('Microsoft.Network/applicationGateways/urlPathMaps', name, 'paths') } } },
      { name: 'rule-green', properties: { ruleType: 'PathBasedRouting', httpListener: { id: resourceId('Microsoft.Network/applicationGateways/httpListeners', name, 'green-listener') }, urlPathMap: { id: resourceId('Microsoft.Network/applicationGateways/urlPathMaps', name, 'paths') } } }
    ]
  }
}
output id string = appgw.id
