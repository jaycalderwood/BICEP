targetScope = 'resourceGroup'
param name string
param adminLogin string = 'sqllogin' // still needed for provisioning
@secure() param adminPassword string
param vnetName string
param subnetName string // must be delegated to Microsoft.Sql/managedInstances
param licenseType string = 'LicenseIncluded'
param storageSizeInGB int = 64
param vCores int = 4
@description('Azure AD admin display name')
param aadAdminLogin string
@description('Azure AD admin objectId (GUID)')
param aadAdminSid string
@description('Tenant ID GUID')
param tenantId string = subscription().tenantId
param azureADOnly bool = true

resource subnet 'Microsoft.Network/virtualNetworks/subnets@2024-03-01' existing = {
  name: '${vnetName}/${subnetName}'
}

resource mi 'Microsoft.Sql/managedInstances@2023-05-01-preview' = {
  name: name
  location: resourceGroup().location
  sku: { name: 'GP_' + string(vCores), tier: 'GeneralPurpose', capacity: vCores }
  properties: {
    administratorLogin: adminLogin
    administratorLoginPassword: adminPassword
    licenseType: licenseType
    storageSizeInGB: storageSizeInGB
    subnetId: subnet.id
    administrators: {
      administratorType: 'ActiveDirectory'
      login: aadAdminLogin
      sid: aadAdminSid
      tenantId: tenantId
    }
    // Some regions expose AD-only via this flag; if unsupported, ignore.
    azureADOnlyAuthentication: azureADOnly
  }
}

output managedInstanceId string = mi.id
