targetScope = 'resourceGroup'
param name string
param vnetName string
param subnetName string
param kvSecretIds array // array of Key Vault cert secret IDs for multiple listeners
param hostnames array   // FQDNs matching certs
param trustedRootCerts array // array of base64-encoded .cer strings (PEM/DER) for client auth roots
param backendAddress string = '10.10.1.4'
param backendPort int = 443

var fePort = 443

resource appgw 'Microsoft.Network/applicationGateways@2024-03-01' = {
  name: name
  location: resourceGroup().location
  sku: { name: 'WAF_v2', tier: 'WAF_v2' }
  properties: {
    autoscaleConfiguration: { minCapacity: 2 }
    gatewayIPConfigurations: [ { name: 'gw', properties: { subnet: { id: resourceId('Microsoft.Network/virtualNetworks/subnets', vnetName, subnetName) } } } ]
    frontendIPConfigurations: [ { name: 'feip', properties: { privateIPAllocationMethod: 'Dynamic', subnet: { id: resourceId('Microsoft.Network/virtualNetworks/subnets', vnetName, subnetName) } } } ]
    frontendPorts: [ { name: 'https', properties: { port: fePort } } ]
    sslCertificates: [for (id, i) in kvSecretIds: { name: 'cert${i}', properties: { keyVaultSecretId: id } } ]
    trustedRootCertificates: [for (c, i) in trustedRootCerts: { name: 'root${i}', properties: { data: c } } ]
    sslProfiles: [ { name: 'mtls', properties: { clientAuthConfiguration: { verifyClientCertIssuerDN: false, verifyClientCertificateRevocation: 'NoCheck' }, trustedClientCertificates: [for (c, i) in trustedRootCerts: { id: resourceId('Microsoft.Network/applicationGateways/trustedRootCertificates', name, 'root${i}') }] } } ]
    backendAddressPools: [ { name: 'bepool', properties: { backendAddresses: [ { ipAddress: backendAddress } ] } } ]
    backendHttpSettingsCollection: [ { name: 'behttps', properties: { port: backendPort, protocol: 'Https', pickHostNameFromBackendAddress: false } } ]
    httpListeners: [for (h, i) in hostnames: { name: 'listener${i}', properties: { hostName: h, requireServerNameIndication: true, frontendIPConfiguration: { id: resourceId('Microsoft.Network/applicationGateways/frontendIPConfigurations', name, 'feip') }, frontendPort: { id: resourceId('Microsoft.Network/applicationGateways/frontendPorts', name, 'https') }, protocol: 'Https', sslCertificate: { id: resourceId('Microsoft.Network/applicationGateways/sslCertificates', name, 'cert${i}') } } } ]
    requestRoutingRules: [for (h, i) in hostnames: { name: 'rule${i}', properties: { ruleType: 'Basic', httpListener: { id: resourceId('Microsoft.Network/applicationGateways/httpListeners', name, 'listener${i}') }, backendAddressPool: { id: resourceId('Microsoft.Network/applicationGateways/backendAddressPools', name, 'bepool') }, backendHttpSettings: { id: resourceId('Microsoft.Network/applicationGateways/backendHttpSettingsCollection', name, 'behttps') }, sslProfile: { id: resourceId('Microsoft.Network/applicationGateways/sslProfiles', name, 'mtls') } } } ]
    webApplicationFirewallConfiguration: { enabled: true, firewallMode: 'Prevention' }
  }
}
output id string = appgw.id
