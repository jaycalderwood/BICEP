targetScope = 'resourceGroup'
param name string
param adminUsername string
@secure() param adminPassword string
param vmSize string = 'Standard_D2s_v5'
param subnetId string
resource nic 'Microsoft.Network/networkInterfaces@2024-03-01' = { name:'${name}-nic', location:resourceGroup().location, properties:{ ipConfigurations:[{ name:'ipconfig1', properties:{ privateIPAllocationMethod:'Dynamic', subnet:{ id: subnetId } } }] } }
resource vm 'Microsoft.Compute/virtualMachines@2024-07-01' = {
  name: name
  location: resourceGroup().location
  properties: {
    hardwareProfile: { vmSize: vmSize }
    osProfile: { computerName:name, adminUsername:adminUsername, adminPassword:adminPassword, windowsConfiguration:{ enableAutomaticUpdates:true, provisionVMAgent:true } }
    storageProfile: { imageReference:{ publisher:'MicrosoftWindowsServer', offer:'WindowsServer', sku:'2022-datacenter-azure-edition', version:'latest' }, osDisk:{ name:'${name}-osdisk', createOption:'FromImage', managedDisk:{ storageAccountType:'Premium_LRS' } } }
    networkProfile: { networkInterfaces:[{ id: nic.id }] }
  }
}
output vmId string = vm.id
