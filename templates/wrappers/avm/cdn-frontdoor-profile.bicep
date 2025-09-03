targetScope = 'resourceGroup'
param name string = 'frontdoor-profile-example'
param location string = resourceGroup().location
module avm_mod 'br/public:avm/res/cdn/profile:0.0.0' = {
  name: 'deploy-frontdoor-profile'
  params: {
    // map module parameters
  }
}
