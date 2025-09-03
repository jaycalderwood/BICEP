targetScope = 'resourceGroup'
param policyName string
param location string = resourceGroup().location
param appRules array = [
  {
    name: 'allow-web'
    protocols: [ { type: 'Http', port: 80 }, { type: 'Https', port: 443 } ]
    sourceAddresses: [ '*' ]
    targetFqdns: [ 'microsoft.com', 'azure.com' ]
  }
]
param netRules array = [
  {
    name: 'allow-dns'
    protocols: [ 'UDP' ]
    sourceAddresses: [ '10.0.0.0/8' ]
    destinationAddresses: [ '168.63.129.16' ]
    destinationPorts: [ '53' ]
  }
]
param dnatRules array = [
  {
    name: 'ssh-to-jumpbox'
    sourceAddresses: [ '*' ]
    destinationAddresses: [ '20.30.40.50' ]
    destinationPorts: [ '22' ]
    translatedAddress: '10.20.1.4'
    translatedPort: '22'
    protocols: [ 'TCP' ]
  }
]

resource pol 'Microsoft.Network/firewallPolicies@2024-03-01' = {
  name: policyName
  location: location
}

resource app 'Microsoft.Network/firewallPolicies/ruleCollectionGroups@2024-03-01' = {
  name: '${policyName}/app-rcg'
  properties: {
    priority: 200
    ruleCollections: [
      {
        name: 'app-rules'
        properties: {
          ruleCollectionType: 'ApplicationRuleCollection'
          action: { type: 'Allow' }
          rules: [for r in appRules: {
            name: r.name
            ruleType: 'ApplicationRule'
            protocols: r.protocols
            sourceAddresses: r.sourceAddresses
            targetFqdns: r.targetFqdns
          }]
        }
      }
    ]
  }
}

resource net 'Microsoft.Network/firewallPolicies/ruleCollectionGroups@2024-03-01' = {
  name: '${policyName}/net-rcg'
  properties: {
    priority: 300
    ruleCollections: [
      {
        name: 'net-rules'
        properties: {
          ruleCollectionType: 'NetworkRuleCollection'
          action: { type: 'Allow' }
          rules: [for r in netRules: {
            name: r.name
            ruleType: 'NetworkRule'
            ipProtocols: r.protocols
            sourceAddresses: r.sourceAddresses
            destinationAddresses: r.destinationAddresses
            destinationPorts: r.destinationPorts
          }]
        }
      }
    ]
  }
}

resource dnat 'Microsoft.Network/firewallPolicies/ruleCollectionGroups@2024-03-01' = {
  name: '${policyName}/dnat-rcg'
  properties: {
    priority: 400
    ruleCollections: [
      {
        name: 'dnat-rules'
        properties: {
          ruleCollectionType: 'FirewallPolicyNatRuleCollection'
          action: { type: 'DNAT' }
          rules: [for r in dnatRules: {
            name: r.name
            ruleType: 'NatRule'
            ipProtocols: r.protocols
            sourceAddresses: r.sourceAddresses
            destinationAddresses: r.destinationAddresses
            destinationPorts: r.destinationPorts
            translatedAddress: r.translatedAddress
            translatedPort: r.translatedPort
          }]
        }
      }
    ]
  }
}

output policyId string = pol.id
