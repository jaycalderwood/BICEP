targetScope = 'resourceGroup'
param name string
param originAHost string
param originBHost string

resource afd 'Microsoft.Cdn/profiles@2024-02-01' = { name: name, location: 'Global', sku: { name: 'Premium_AzureFrontDoor' } }
resource ep 'Microsoft.Cdn/profiles/afdEndpoints@2024-02-01' = { name: '${name}/${name}-ep', properties: { enabledState: 'Enabled' } }

resource ogA 'Microsoft.Cdn/profiles/originGroups@2024-02-01' = { name: '${name}/${name}-og-a', properties: { healthProbeSettings: { probePath: '/', probeMethod: 'GET', probeIntervalInSeconds: 60, probeProtocol: 'Http' }, loadBalancingSettings: { sampleSize: 4, successfulSamplesRequired: 3 } } }
resource ogB 'Microsoft.Cdn/profiles/originGroups@2024-02-01' = { name: '${name}/${name}-og-b', properties: { healthProbeSettings: { probePath: '/', probeMethod: 'GET', probeIntervalInSeconds: 60, probeProtocol: 'Http' }, loadBalancingSettings: { sampleSize: 4, successfulSamplesRequired: 3 } } }

resource originA 'Microsoft.Cdn/profiles/originGroups/origins@2024-02-01' = { name: '${name}/${name}-og-a/${name}-origin-a', properties: { hostName: originAHost, httpPort: 80, httpsPort: 443, originHostHeader: originAHost } }
resource originB 'Microsoft.Cdn/profiles/originGroups/origins@2024-02-01' = { name: '${name}/${name}-og-b/${name}-origin-b', properties: { hostName: originBHost, httpPort: 80, httpsPort: 443, originHostHeader: originBHost } }

resource routeA 'Microsoft.Cdn/profiles/afdEndpoints/routes@2024-02-01' = { name: '${name}/${name}-ep/route-a', properties: { originGroup: { id: ogA.id }, patternsToMatch: ['/siteA/*'], supportedProtocols: ['Http','Https'], forwardingProtocol: 'MatchRequest', httpsRedirect: 'Enabled', linkToDefaultDomain: 'Enabled' } }
resource routeB 'Microsoft.Cdn/profiles/afdEndpoints/routes@2024-02-01' = { name: '${name}/${name}-ep/route-b', properties: { originGroup: { id: ogB.id }, patternsToMatch: ['/siteB/*'], supportedProtocols: ['Http','Https'], forwardingProtocol: 'MatchRequest', httpsRedirect: 'Enabled', linkToDefaultDomain: 'Enabled' } }

// WAF policies per-route
resource wafA 'Microsoft.Cdn/profiles/securityPolicies@2024-02-01' = {
  name: '${name}/${name}-waf-a'
  properties: {
    parameters: {
      type: 'WebApplicationFirewall'
      wafPolicy: { policySettings: { enabledState: 'Enabled', mode: 'Prevention' }, managedRuleSets: [ { ruleSetType: 'DefaultRuleSet', ruleSetVersion: '2.1' } ] }
      associations: [ { patternsToMatch: ['/siteA/*'], domains: [ { id: ep.id } ] } ]
    }
  }
}
resource wafB 'Microsoft.Cdn/profiles/securityPolicies@2024-02-01' = {
  name: '${name}/${name}-waf-b'
  properties: {
    parameters: {
      type: 'WebApplicationFirewall'
      wafPolicy: { policySettings: { enabledState: 'Enabled', mode: 'Detection' }, managedRuleSets: [ { ruleSetType: 'DefaultRuleSet', ruleSetVersion: '2.1' } ] }
      associations: [ { patternsToMatch: ['/siteB/*'], domains: [ { id: ep.id } ] } ]
    }
  }
}
