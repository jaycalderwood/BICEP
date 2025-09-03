targetScope = 'resourceGroup'
param name string = 'namespace-example'
param location string = resourceGroup().location
module avm_mod 'br/public:avm/res/event-hub/namespace:0.0.0' = {
  name: 'deploy-namespace'
  params: {
    // map module parameters
  }
}
