targetScope = 'resourceGroup'

@description('Globally unique name for the Azure Static Web App.')
param staticWebAppName string

@description('Azure region for the Static Web App.')
param location string = resourceGroup().location

@description('Optional custom hostname, such as www.example.com.')
param customDomainName string = ''

resource staticWebApp 'Microsoft.Web/staticSites@2022-09-01' = {
  name: staticWebAppName
  location: location
  sku: {
    name: 'Free'
    tier: 'Free'
  }
  properties: {}
}

resource customDomain 'Microsoft.Web/staticSites/customDomains@2022-09-01' = if (!empty(customDomainName)) {
  parent: staticWebApp
  name: customDomainName
  properties: {
    validationMethod: 'dns-txt-token'
  }
}

output defaultHostname string = staticWebApp.properties.defaultHostname
output customDomainValidationToken string = !empty(customDomainName) ? customDomain!.properties.validationToken : ''
