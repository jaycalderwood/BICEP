targetScope = 'resourceGroup'
param name string = 'application-gateway-waf-policy-example'
param location string = resourceGroup().location
module avm_mod 'br/public:avm/res/network/application-gateway-web-application-firewall-policies:0.0.0' = {
  name: 'deploy-application-gateway-waf-policy'
  params: {
    // map module parameters
  }
}
