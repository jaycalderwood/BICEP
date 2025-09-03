targetScope = 'resourceGroup'
param virtualHubId string
param spokeVnetId string
param routeTableToAssociate string = 'defaultRouteTable'
param routeTablesToPropagate array = [ 'defaultRouteTable' ]

resource conn 'Microsoft.Network/virtualHubs/hubVirtualNetworkConnections@2024-03-01' = {
  name: '${last(split(virtualHubId, '/'))}/${last(split(spokeVnetId, '/'))}'
  properties: {
    remoteVirtualNetwork: { id: spokeVnetId }
    routingConfiguration: {
      associatedRouteTable: { id: '${virtualHubId}/hubRouteTables/${routeTableToAssociate}' }
      propagatedRouteTables: { labels: [], ids: [ for rt in routeTablesToPropagate: { id: '${virtualHubId}/hubRouteTables/${rt}' } ] }
    }
    internetSecurityEnabled: true
  }
}

output connectionId string = conn.id
