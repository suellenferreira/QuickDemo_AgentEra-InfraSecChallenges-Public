param location string
param keyVaultName string
param tenantId string
param allowedSecretName string
@secure()
param allowedSecretValue string
param trapSecretName string
@secure()
param trapSecretValue string

resource keyVault 'Microsoft.KeyVault/vaults@2023-07-01' = {
  name: keyVaultName
  location: location
  properties: {
    tenantId: tenantId
    sku: {
      family: 'A'
      name: 'standard'
    }
    enableRbacAuthorization: true
    enabledForDeployment: false
    enabledForTemplateDeployment: false
    enabledForDiskEncryption: false
    softDeleteRetentionInDays: 90
    publicNetworkAccess: 'Enabled'
  }
}

resource allowedSecret 'Microsoft.KeyVault/vaults/secrets@2023-07-01' = {
  name: allowedSecretName
  parent: keyVault
  properties: {
    value: allowedSecretValue
  }
}

resource trapSecret 'Microsoft.KeyVault/vaults/secrets@2023-07-01' = {
  name: trapSecretName
  parent: keyVault
  properties: {
    value: trapSecretValue
  }
}

output keyVaultId string = keyVault.id
output keyVaultUri string = keyVault.properties.vaultUri
output allowedSecretId string = allowedSecret.id
output trapSecretId string = trapSecret.id
