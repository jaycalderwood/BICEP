targetScope = 'resourceGroup'
param firewallPolicyName string
param publicIp string // public IPv4 address on Azure Firewall
param jumpboxPrivateIp string // VM IP inside spoke
param destPorts array = [ '22' ]

resource pol 'Microsoft.Network/firewallPolicies@2024-03-01' existing = {
  name: firewallPolicyName
}

resource dnat 'Microsoft.Network/firewallPolicies/ruleCollectionGroups@2024-03-01' = {
  name: '${firewallPolicyName}/dnat-jumpbox'
  properties: {
    priority: 350
    ruleCollections: [
      {
        name: 'jumpbox-dnat'
        properties: {
          ruleCollectionType: 'FirewallPolicyNatRuleCollection'
          action: { type: 'DNAT' }
          rules: [
            {
              name: 'dnat-jumpbox'
              ruleType: 'NatRule'
              ipProtocols: [ 'TCP' ]
              sourceAddresses: [ '*' ]
              destinationAddresses: [ publicIp ]
              destinationPorts: destPorts
              translatedAddress: jumpboxPrivateIp
              translatedPort: destPorts[0]
            }
          ]
        }
      }
    ]
  }
}
output rcgId string = dnat.id
