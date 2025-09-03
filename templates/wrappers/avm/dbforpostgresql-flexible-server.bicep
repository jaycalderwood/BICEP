// SEED WRAPPER for AVM module: avm/res/db-for-postgresql/flexible-server
// Update the version below from 0.0.0 to a real published tag per module index.
// See: https://aka.ms/AVM/ModuleIndex/Bicep
targetScope = 'resourceGroup'

// Add/adjust params to match AVM module contract for avm/res/db-for-postgresql/flexible-server
// These are common examples; check the module README for exact names/types.
param name string = 'flexible-server-example'
param location string = resourceGroup().location

module avm_mod 'br/public:avm/res/db-for-postgresql/flexible-server:0.0.0' = {
  name: 'deploy-flexible-server'
  params: {
    // TODO: map parameters; e.g. for storage account:
    // name: name
    // location: location
  }
}

output id string = avm_mod.outputs?.id
