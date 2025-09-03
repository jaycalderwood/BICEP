// SEED WRAPPER for AVM module: avm/res/web/function-app
// Update the version below from 0.0.0 to a real published tag per module index.
// See: https://aka.ms/AVM/ModuleIndex/Bicep
targetScope = 'resourceGroup'

// Add/adjust params to match AVM module contract for avm/res/web/function-app
// These are common examples; check the module README for exact names/types.
param name string = 'function-app-example'
param location string = resourceGroup().location

module avm_mod 'br/public:avm/res/web/function-app:0.0.0' = {
  name: 'deploy-function-app'
  params: {
    // TODO: map parameters; e.g. for storage account:
    // name: name
    // location: location
  }
}

output id string = avm_mod.outputs?.id
