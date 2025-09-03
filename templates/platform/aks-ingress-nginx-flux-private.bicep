targetScope = 'resourceGroup'
param aksName string
param repoUrl string = 'https://github.com/kubernetes/ingress-nginx'
param branch string = 'main'
@description('Path containing manifests that set internal LoadBalancer annotations e.g., service.beta.kubernetes.io/azure-load-balancer-internal: "true"')
param path string = 'deploy/static/provider/cloud'

resource aks 'Microsoft.ContainerService/managedClusters@2024-05-01' existing = {
  name: aksName
}

resource flux 'Microsoft.KubernetesConfiguration/fluxConfigurations@2022-11-01' = {
  name: 'ingress-nginx'
  scope: aks
  properties: {
    namespace: 'ingress-nginx'
    sourceKind: 'GitRepository'
    gitRepository: { url: repoUrl, branch: branch, syncIntervalInSeconds: 60 }
    kustomizations: {
      nginx: { path: path, prune: true, syncIntervalInSeconds: 60 }
    }
    suspend: false
  }
}
output fluxId string = flux.id
