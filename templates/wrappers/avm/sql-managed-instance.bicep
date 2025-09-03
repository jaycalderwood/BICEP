targetScope = 'resourceGroup'
param name string = 'managed-instance-example'
param location string = resourceGroup().location
module avm_mod 'br/public:avm/res/sql/managed-instance:0.0.0' = {
  name: 'deploy-managed-instance'
  params: {
    // map module parameters
  }
}
