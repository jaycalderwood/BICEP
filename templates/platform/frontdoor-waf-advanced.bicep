targetScope = 'resourceGroup'
param name string
param originHost string
param tier string = 'Premium_AzureFrontDoor'

resource afd 'Microsoft.Cdn/profiles@2024-02-01' = { name: name, location: 'Global', sku: { name: tier } }
resource ep 'Microsoft.Cdn/profiles/afdEndpoints@2024-02-01' = { name: '${name}/${name}-ep', properties: { enabledState: 'Enabled' } }
resource og 'Microsoft.Cdn/profiles/originGroups@2024-02-01' = { name: '${name}/${name}-og', properties: { healthProbeSettings: { probePath: '/', probeMethod: 'GET', probeIntervalInSeconds: 60, probeProtocol: 'Http' }, loadBalancingSettings: { sampleSize: 4, successfulSamplesRequired: 3, additionalLatencyInMilliseconds: 0 } } }
resource origin 'Microsoft.Cdn/profiles/originGroups/origins@2024-02-01' = { name: '${name}/${name}-og/${name}-origin', properties: { hostName: originHost, httpPort: 80, httpsPort: 443, originHostHeader: originHost } }
resource route 'Microsoft.Cdn/profiles/afdEndpoints/routes@2024-02-01' = { name: '${name}/${name}-ep/default', properties: { originGroup: { id: og.id }, supportedProtocols: [ 'Http','Https' ], linkToDefaultDomain: 'Enabled', httpsRedirect: 'Enabled', forwardingProtocol: 'MatchRequest', patternsToMatch: [ '/*' ] } }

resource waf 'Microsoft.Cdn/profiles/securityPolicies@2024-02-01' = {
  name: '${name}/${name}-waf'
  properties: {
    parameters: {
      type: 'WebApplicationFirewall'
      wafPolicy: {
        policySettings: { enabledState: 'Enabled', mode: 'Prevention' }
        managedRuleSets: [
          {
            ruleSetType: 'DefaultRuleSet'
            ruleSetVersion: '2.1'
            exclusions: [
              { matchVariable: 'RequestHeaderNames', selectorMatchOperator: 'Equals', selector: 'X-Ignore-Header' }
            ]
          }
        ]
        customRules: [
          { name: 'block-bad-bots', enabledState: 'Enabled', priority: 100, ruleType: 'MatchRule', action: 'Block',
            matchConditions: [ { matchVariable: 'RequestHeader', selector: 'User-Agent', operator: 'Contains', matchValue: [ 'BadBot' ], transforms: [ 'Lowercase' ] } ] },
          { name: 'rate-limit-ip', enabledState: 'Enabled', priority: 200, ruleType: 'RateLimitRule', action: 'Block', rateLimitDurationInMinutes: 1, rateLimitThreshold: 200,
            matchConditions: [ { matchVariable: 'SocketAddr', operator: 'IPMatch', matchValue: [ '0.0.0.0/0' ] } ] }
        ]
      }
      associations: [ { patternsToMatch: [ '/*' ], domains: [ { id: ep.id } ] } ]
    }
  }
}
