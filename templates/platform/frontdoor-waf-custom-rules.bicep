targetScope = 'resourceGroup'
param name string
param originHost string // e.g., myapp.azurewebsites.net
param tier string = 'Standard_AzureFrontDoor'
param customRuleName string = 'block-bad-bots'
param customRuleMatchHeader string = 'User-Agent'
param customRuleMatchValue string = 'BadBot'

resource afd 'Microsoft.Cdn/profiles@2024-02-01' = {
  name: name
  location: 'Global'
  sku: { name: tier }
}

resource endpoint 'Microsoft.Cdn/profiles/afdEndpoints@2024-02-01' = {
  name: '${name}/${name}-ep'
  properties: { enabledState: 'Enabled' }
}

resource og 'Microsoft.Cdn/profiles/originGroups@2024-02-01' = {
  name: '${name}/${name}-og'
  properties: {
    healthProbeSettings: { probePath: '/', probeMethod: 'GET', probeIntervalInSeconds: 60, probeProtocol: 'Http' }
    loadBalancingSettings: { sampleSize: 4, successfulSamplesRequired: 3, additionalLatencyInMilliseconds: 0 }
  }
}

resource origin 'Microsoft.Cdn/profiles/originGroups/origins@2024-02-01' = {
  name: '${name}/${name}-og/${name}-origin'
  properties: { hostName: originHost, httpPort: 80, httpsPort: 443, originHostHeader: originHost, priority: 1, weight: 100 }
}

resource route 'Microsoft.Cdn/profiles/afdEndpoints/routes@2024-02-01' = {
  name: '${name}/${name}-ep/default'
  properties: {
    originGroup: { id: og.id }
    originPath: ''
    supportedProtocols: [ 'Http', 'Https' ]
    linkToDefaultDomain: 'Enabled'
    httpsRedirect: 'Enabled'
    forwardingProtocol: 'MatchRequest'
    patternsToMatch: [ '/*' ]
  }
}

resource waf 'Microsoft.Cdn/profiles/securityPolicies@2024-02-01' = {
  name: '${name}/${name}-waf'
  properties: {
    parameters: {
      type: 'WebApplicationFirewall'
      wafPolicy: {
        policySettings: { enabledState: 'Enabled', mode: 'Prevention' }
        managedRuleSets: [ { ruleSetType: 'DefaultRuleSet', ruleSetVersion: '2.1' } ]
        customRules: [
          {
            name: customRuleName
            enabledState: 'Enabled'
            priority: 100
            ruleType: 'MatchRule'
            action: 'Block'
            matchConditions: [
              {
                matchVariable: 'RequestHeader'
                selector: customRuleMatchHeader
                operator: 'Contains'
                negationConditon: false
                matchValue: [ customRuleMatchValue ]
                transforms: [ 'Lowercase' ]
              }
            ]
          }
        ]
      }
      associations: [
        {
          patternsToMatch: [ '/*' ]
          domains: [ { id: endpoint.id } ]
        }
      ]
    }
  }
}

output frontDoorId string = afd.id
