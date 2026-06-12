// ============================================================
//  ACR + AKS ACR Integration — Bicep
//  Allows AKS to pull images from ACR via Managed Identity
// ============================================================

@description('Azure region')
param location string = resourceGroup().location

@description('ACR name — must be globally unique')
param acrName string = 'onlineboutiquekml'

@description('SKU for the registry')
@allowed([
  'Basic'
  'Standard'
])
param acrSku string = 'Basic'

@description('AKS cluster name — must already exist')
param aksClusterName string = 'aks-arc-test'

// ============================================================
// ACR
// ============================================================
resource acr 'Microsoft.ContainerRegistry/registries@2023-01-01-preview' = {
  name: acrName
  location: location
  sku: {
    name: acrSku
  }
  properties: {
    adminUserEnabled: false          // ← disable admin user, not needed anymore
  }
  tags: {
    environment: 'dev'
    project: 'online-boutique'
    managedBy: 'bicep'
  }
}

// ============================================================
// Reference existing AKS cluster
// to get its kubelet identity
// ============================================================
resource aksCluster 'Microsoft.ContainerService/managedClusters@2024-02-01' existing = {
  name: aksClusterName
}

// ============================================================
// AcrPull role definition — built in Azure role, fixed ID
// ============================================================
resource acrPullRole 'Microsoft.Authorization/roleDefinitions@2022-04-01' existing = {
  scope: subscription()
  name: '7f951dda-4ed3-4680-a7ca-43fe172d538d'   // AcrPull built-in role ID
}

// ============================================================
// Assign AcrPull role to AKS kubelet identity on ACR
// ============================================================
resource acrPullAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(acr.id, aksCluster.properties.identityProfile.kubeletidentity.objectId, acrPullRole.id)
  scope: acr
  properties: {
    roleDefinitionId: acrPullRole.id
    principalId: aksCluster.properties.identityProfile.kubeletidentity.objectId
    principalType: 'ServicePrincipal'
  }
}

// ============================================================
// Outputs
// ============================================================
output acrName string = acr.name
output acrLoginServer string = acr.properties.loginServer
output kubeletIdentityObjectId string = aksCluster.properties.identityProfile.kubeletidentity.objectId
