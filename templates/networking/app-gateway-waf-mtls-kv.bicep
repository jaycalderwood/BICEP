targetScope = 'resourceGroup'
param name string
param vnetName string
param subnetName string
param kvSecretId string // https://<kv>.vault.azure.net/secrets/<name>/<ver> for server cert
@secure() param trustedRootCertData string // Base64-encoded .cer (PEM/DER) used for client auth
param backendAddress string = '10.10.1.4'
param backendPort int = 443

resource appgw 'Microsoft.Network/applicationGateways@2024-03-01' = {
  name: name
  location: resourceGroup().location
  sku: { name: 'WAF_v2', tier: 'WAF_v2' }
  properties: {
    autoscaleConfiguration: { minCapacity: 1 }
    gatewayIPConfigurations: [ { name: 'gw', properties: { subnet: { id: resourceId('Microsoft.Network/virtualNetworks/subnets', vnetName, subnetName) } } } ]
    frontendIPConfigurations: [ { name: 'feip', properties: { privateIPAllocationMethod: 'Dynamic', subnet: { id: resourceId('Microsoft.Network/virtualNetworks/subnets', vnetName, subnetName) } } } ]
    frontendPorts: [ { name: 'https', properties: { port: 443 } } ]
    sslCertificates: [ { name: 'ssl-from-kv', properties: { keyVaultSecretId: kvSecretId } } ]
    trustedRootCertificates: [ { name: 'client-root', properties: { data: trustedRootCertData } } ]
    authenticationCertificates: []
    backendAddressPools: [ { name: 'bepool', properties: { backendAddresses: [ { ipAddress: backendAddress } ] } } ]
    backendHttpSettingsCollection: [ { name: 'behttps', properties: { port: backendPort, protocol: 'Https' } } ]
    httpListeners: [
      { name: 'listener', properties: {
          frontendIPConfiguration: { id: appgw.properties.frontendIPConfigurations[0].id },
          frontendPort: { id: appgw.properties.frontendPorts[0].id },
          protocol: 'Https',
          sslCertificate: { id: appgw.properties.sslCertificates[0].id },
          requireServerNameIndication: true
      } }
    ]
    sslProfiles: [ { name: 'mtls', properties: { clientAuthConfiguration: { verifyClientCertIssuerDN: false, verifyClientCertificateRevocation: 'NoCheck', clientCertIssuerDN: [] }, trustedClientCertificates: [ { id: appgw.properties.trustedRootCertificates[0].id } ] } } ]
    requestRoutingRules: [ { name: 'rule1', properties: { ruleType: 'Basic', httpListener: { id: appgw.properties.httpListeners[0].id }, backendAddressPool: { id: appgw.properties.backendAddressPools[0].id }, backendHttpSettings: { id: appgw.properties.backendHttpSettingsCollection[0].id }, sslProfile: { id: appgw.properties.sslProfiles[0].id } } } ]
    webApplicationFirewallConfiguration: { enabled: true, firewallMode: 'Prevention' }
  }
}
output id string = appgw.id
