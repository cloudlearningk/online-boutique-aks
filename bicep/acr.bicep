// ============================================================
//  ACR Deployment — Bicep
//  Allowed SKUs: Basic, Standard
// ============================================================

@description('Azure region to deploy into')
param location string = resourceGroup().location

@description('Name of the container registry — must be globally unique, alphanumeric only')
param acrName string = 'onlineboutiqueacr1'

@description('SKU for the registry')
@allowed([
  'Basic'
  'Standard'
])
param acrSku string = 'Basic'

@description('Enable admin user for manual docker login')
param adminUserEnabled bool = true

// ============================================================
// Container Registry
// ============================================================
resource acr 'Microsoft.ContainerRegistry/registries@2023-01-01-preview' = {
  name: acrName
  location: location
  sku: {
    name: acrSku
  }
  properties: {
    adminUserEnabled: adminUserEnabled
  }
  tags: {
    environment: 'dev'
    project: 'online-boutique'
    managedBy: 'bicep'
  }
}

// ============================================================
// Outputs
// ============================================================
output acrName string = acr.name
output acrLoginServer string = acr.properties.loginServer
