// SEED WRAPPER for AVM module: avm/res/compute/virtual-machine
// Update the version below from 0.0.0 to a real published tag per module index.
// See: https://aka.ms/AVM/ModuleIndex/Bicep
targetScope = 'resourceGroup'

// Add/adjust params to match AVM module contract for avm/res/compute/virtual-machine
// These are common examples; check the module README for exact names/types.
param name string = 'virtual-machine-example'
param location string = resourceGroup().location

module avm_mod 'br/public:avm/res/compute/virtual-machine:0.0.0' = {
  name: 'deploy-virtual-machine'
  params: {
    // TODO: map parameters; e.g. for storage account:
    // name: name
    // location: location
  }
}

output id string = avm_mod.outputs?.id
