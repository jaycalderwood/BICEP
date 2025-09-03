// SEED WRAPPER for AVM module: avm/res/network/private-dns-zone
// Update the version below from 0.0.0 to a real published tag per module index.
// See: https://aka.ms/AVM/ModuleIndex/Bicep
targetScope = 'resourceGroup'

// Add/adjust params to match AVM module contract for avm/res/network/private-dns-zone
// These are common examples; check the module README for exact names/types.
param name string = 'private-dns-zone-example'
param location string = resourceGroup().location

module avm_mod 'br/public:avm/res/network/private-dns-zone:0.0.0' = {
  name: 'deploy-private-dns-zone'
  params: {
    // TODO: map parameters; e.g. for storage account:
    // name: name
    // location: location
  }
}

output id string = avm_mod.outputs?.id
