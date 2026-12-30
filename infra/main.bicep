targetScope = 'resourceGroup'

@description('Globally unique name for the Azure Storage account.')
@minLength(3)
@maxLength(24)
param storageAccountName string

@description('Azure region for the static site.')
param location string = resourceGroup().location

@description('Optional custom subdomain, such as www.example.com. Leave empty to use the Storage website endpoint.')
param customDomainName string = ''

@description('Globally unique Front Door endpoint name. Used only when customDomainName is set.')
param frontDoorEndpointName string = 'blog-${uniqueString(resourceGroup().id)}'

var useCustomDomain = !empty(customDomainName)

resource storageAccount 'Microsoft.Storage/storageAccounts@2023-01-01' = {
  name: storageAccountName
  location: location
  kind: 'StorageV2'
  sku: {
    name: 'Standard_LRS'
  }
  properties: {
    allowBlobPublicAccess: false
    minimumTlsVersion: 'TLS1_2'
    supportsHttpsTrafficOnly: true
  }
}

resource staticWebsite 'Microsoft.Storage/storageAccounts/blobServices@2025-08-01' = {
  parent: storageAccount
  name: 'default'
  properties: {
    staticWebsite: {
      enabled: true
      indexDocument: 'index.html'
    }
  }
}

resource frontDoor 'Microsoft.Cdn/profiles@2024-02-01' = if (useCustomDomain) {
  name: 'blog-front-door'
  location: 'global'
  sku: {
    name: 'Standard_AzureFrontDoor'
  }
}

resource frontDoorEndpoint 'Microsoft.Cdn/profiles/afdEndpoints@2024-02-01' = if (useCustomDomain) {
  parent: frontDoor
  name: frontDoorEndpointName
  location: 'global'
  properties: {
    enabledState: 'Enabled'
  }
}

resource originGroup 'Microsoft.Cdn/profiles/originGroups@2024-02-01' = if (useCustomDomain) {
  parent: frontDoor
  name: 'blog-origin-group'
  properties: {
    loadBalancingSettings: {
      sampleSize: 4
      successfulSamplesRequired: 3
    }
    healthProbeSettings: {
      probePath: '/'
      probeRequestType: 'HEAD'
      probeProtocol: 'Https'
      probeIntervalInSeconds: 100
    }
  }
}

resource origin 'Microsoft.Cdn/profiles/originGroups/origins@2024-02-01' = if (useCustomDomain) {
  parent: originGroup
  name: 'storage-static-website'
  properties: {
    enabledState: 'Enabled'
    enforceCertificateNameCheck: true
    hostName: replace(replace(storageAccount.properties.primaryEndpoints.web, 'https://', ''), '/', '')
    httpsPort: 443
    originHostHeader: replace(replace(storageAccount.properties.primaryEndpoints.web, 'https://', ''), '/', '')
    priority: 1
    weight: 1000
  }
}

resource customDomain 'Microsoft.Cdn/profiles/customDomains@2024-02-01' = if (useCustomDomain) {
  parent: frontDoor
  name: 'blog-custom-domain'
  properties: {
    hostName: customDomainName
    tlsSettings: {
      certificateType: 'ManagedCertificate'
      minimumTlsVersion: 'TLS12'
    }
  }
}

resource route 'Microsoft.Cdn/profiles/afdEndpoints/routes@2024-02-01' = if (useCustomDomain) {
  parent: frontDoorEndpoint
  name: 'blog-route'
  dependsOn: [
    origin
  ]
  properties: {
    customDomains: [
      {
        id: customDomain!.id
      }
    ]
    enabledState: 'Enabled'
    forwardingProtocol: 'HttpsOnly'
    httpsRedirect: 'Enabled'
    linkToDefaultDomain: 'Enabled'
    originGroup: {
      id: originGroup!.id
    }
    patternsToMatch: [
      '/*'
    ]
    supportedProtocols: [
      'Http'
      'Https'
    ]
  }
}

output websiteUrl string = storageAccount.properties.primaryEndpoints.web
output frontDoorEndpointHostName string = useCustomDomain ? frontDoorEndpoint!.properties.hostName : ''
output customDomainValidationDnsTxtRecordName string = useCustomDomain ? '_dnsauth.${customDomainName}' : ''
output customDomainValidationDnsTxtRecordValue string = useCustomDomain ? customDomain!.properties.validationProperties.validationToken : ''
