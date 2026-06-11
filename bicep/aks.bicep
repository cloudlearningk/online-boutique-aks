// ============================================================
//  AKS Test Cluster — Bicep Deployment
//  Constraints:
//    VM Size  : Standard_D2s_v3
//    Max Pools: 1
//    Max Nodes: 2 per pool
// ============================================================

@description('Azure region to deploy into')
param location string = resourceGroup().location

@description('Name of the AKS cluster')
param clusterName string = 'aks-arc-test'

@description('Kubernetes version')
param kubernetesVersion string = '1.35.4'

@description('Number of nodes in the system node pool (1 or 2)')
@minValue(1)
@maxValue(2)
param nodeCount int = 1

@description('DNS prefix for the cluster')
param dnsPrefix string = 'aks-arc-test'

@description('SSH public key for Linux nodes (optional — leave blank to skip)')
param sshPublicKey string = ''

@description('Linux node admin username')
param adminUsername string = 'azureuser'

// ============================================================
// AKS Cluster
// ============================================================
resource aksCluster 'Microsoft.ContainerService/managedClusters@2024-02-01' = {
  name: clusterName
  location: location
  identity: {
    type: 'SystemAssigned'             // No service principal needed
  }
  sku: {
    name: 'Base'
    tier: 'Free'                       // Free tier — fine for testing
  }
  properties: {
    kubernetesVersion: kubernetesVersion
    dnsPrefix: dnsPrefix
    enableRBAC: true

    // --------------------------------------------------------
    // System node pool — the ONLY pool (max 1 allowed)
    // --------------------------------------------------------
    agentPoolProfiles: [
      {
        name: 'systempool'
        count: nodeCount
        minCount: 1
        maxCount: 2
        enableAutoScaling: true
        vmSize: 'Standard_D2s_v3'      // Allowed VM size
        osType: 'Linux'
        osSKU: 'Ubuntu'
        mode: 'System'
        type: 'VirtualMachineScaleSets'
        availabilityZones: []          // No zone requirement for test cluster
        enableNodePublicIP: false
        osDiskSizeGB: 30               // Smallest practical disk for test
        osDiskType: 'Managed'
        maxPods: 110
        nodeTaints: []
        tags: {
          purpose: 'arc-test'
        }
      }
    ]

    // --------------------------------------------------------
    // Networking — kubenet is simplest for test, no extra VNet needed
    // --------------------------------------------------------
    networkProfile: {
      networkPlugin: 'kubenet'
      loadBalancerSku: 'standard'
      outboundType: 'loadBalancer'
    }

    // --------------------------------------------------------
    // Linux profile
    // --------------------------------------------------------
    linuxProfile: empty(sshPublicKey) ? null : {
      adminUsername: adminUsername
      ssh: {
        publicKeys: [
          {
            keyData: sshPublicKey
          }
        ]
      }
    }

    // --------------------------------------------------------
    // Add-ons — keeping minimal for test cluster
    // --------------------------------------------------------
    addonProfiles: {
      azurePolicy: {
        enabled: false
      }
      httpApplicationRouting: {
        enabled: false
      }
      omsAgent: {
        enabled: false                 // Disable monitoring to save cost on test
      }
    }

    // Auto-upgrade off — pin version for stability during testing
    autoUpgradeProfile: {
      upgradeChannel: 'none'
    }
  }

  tags: {
    environment: 'test'
    project: 'arc-runner'
    managedBy: 'bicep'
  }
}

// ============================================================
// Outputs — use these after deployment
// ============================================================
output clusterName string = aksCluster.name
output resourceGroupName string = resourceGroup().name
output location string = aksCluster.location
output kubernetesVersion string = aksCluster.properties.kubernetesVersion
output fqdn string = aksCluster.properties.fqdn

// Run this after deployment to get kubectl credentials:
// az aks get-credentials --resource-group <RG> --name aks-arc-test
