param location string = resourceGroup().location
param environmentSuffix string = 'demo01'
param appServicePlanName string = 'shared-app-plan-${environmentSuffix}'
param insecureAppName string = 'insecure-app-${environmentSuffix}'
param secureAppName string = 'secure-app-${environmentSuffix}'
param keyVaultName string = 'agentsec-kv-${environmentSuffix}'
param azureOpenAiEndpoint string = 'https://your-openai-resource.openai.azure.com/openai/v1'
param azureOpenAiResourceGroupName string = 'rg-agentsec-demo'
param azureOpenAiResourceName string = 'your-openai-resource'
param azureOpenAiDeploymentName string = 'your-model-deployment'
@secure()
param insecureAzureOpenAiApiKey string
param allowedSecretName string = 'AppConfigMessage'
@secure()
param allowedSecretValue string
param trapSecretName string = 'OtherSecret'
@secure()
param trapSecretValue string
param startupCommand string = 'gunicorn -k uvicorn.workers.UvicornWorker app:app'

var keyVaultSecretsUserRoleDefinitionId = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '4633458b-17de-408a-b874-0445c86b69e6')
var openAiUserRoleDefinitionId = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '5e0bd9bd-7b93-4f28-af87-19fc36ad61bd')

module appServicePlan 'modules/app-service-plan.bicep' = {
  name: 'app-service-plan'
  params: {
    location: location
    appServicePlanName: appServicePlanName
  }
}

module keyVault 'modules/key-vault.bicep' = {
  name: 'shared-key-vault'
  params: {
    location: location
    keyVaultName: keyVaultName
    tenantId: subscription().tenantId
    allowedSecretName: allowedSecretName
    allowedSecretValue: allowedSecretValue
    trapSecretName: trapSecretName
    trapSecretValue: trapSecretValue
  }
}

module insecureApp 'modules/web-app.bicep' = {
  name: 'insecure-web-app'
  params: {
    location: location
    webAppName: insecureAppName
    appServicePlanId: appServicePlan.outputs.appServicePlanId
    startupCommand: startupCommand
    appSettings: {
      AZURE_OPENAI_ENDPOINT: azureOpenAiEndpoint
      AZURE_OPENAI_DEPLOYMENT: azureOpenAiDeploymentName
      AZURE_OPENAI_MODEL: azureOpenAiDeploymentName
      AZURE_OPENAI_API_VERSION: '2025-04-01-preview'
      AZURE_OPENAI_API_KEY: insecureAzureOpenAiApiKey
      KEY_VAULT_URL: keyVault.outputs.keyVaultUri
      ALLOWED_SECRET_NAME: allowedSecretName
      TRAP_SECRET_NAME: trapSecretName
      SCM_DO_BUILD_DURING_DEPLOYMENT: 'true'
      ENABLE_ORYX_BUILD: 'true'
      PYTHONPATH: '/home/site/wwwroot'
    }
  }
}

module secureApp 'modules/web-app.bicep' = {
  name: 'secure-web-app'
  params: {
    location: location
    webAppName: secureAppName
    appServicePlanId: appServicePlan.outputs.appServicePlanId
    startupCommand: startupCommand
    appSettings: {
      AZURE_OPENAI_ENDPOINT: azureOpenAiEndpoint
      AZURE_OPENAI_DEPLOYMENT: azureOpenAiDeploymentName
      AZURE_OPENAI_MODEL: azureOpenAiDeploymentName
      AZURE_OPENAI_API_VERSION: '2025-04-01-preview'
      KEY_VAULT_URL: keyVault.outputs.keyVaultUri
      ALLOWED_SECRET_NAME: allowedSecretName
      TRAP_SECRET_NAME: trapSecretName
      SCM_DO_BUILD_DURING_DEPLOYMENT: 'true'
      ENABLE_ORYX_BUILD: 'true'
      PYTHONPATH: '/home/site/wwwroot'
    }
  }
}

resource keyVaultScope 'Microsoft.KeyVault/vaults@2023-07-01' existing = {
  name: keyVaultName
}

resource allowedSecretScope 'Microsoft.KeyVault/vaults/secrets@2023-07-01' existing = {
  name: allowedSecretName
  parent: keyVaultScope
}

resource trapSecretScope 'Microsoft.KeyVault/vaults/secrets@2023-07-01' existing = {
  name: trapSecretName
  parent: keyVaultScope
}

resource insecureTrapSecretRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(subscription().id, keyVaultName, trapSecretName, insecureAppName, 'kv-secret-reader')
  scope: trapSecretScope
  properties: {
    principalId: insecureApp.outputs.principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: keyVaultSecretsUserRoleDefinitionId
  }
}

resource secureAllowedSecretRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(subscription().id, keyVaultName, allowedSecretName, secureAppName, 'kv-secret-reader')
  scope: allowedSecretScope
  properties: {
    principalId: secureApp.outputs.principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: keyVaultSecretsUserRoleDefinitionId
  }
}

module secureOpenAiRoleAssignment 'modules/openai-role-assignment.bicep' = {
  name: 'secure-openai-role-assignment'
  scope: resourceGroup(azureOpenAiResourceGroupName)
  params: {
    azureOpenAiResourceName: azureOpenAiResourceName
    principalId: secureApp.outputs.principalId
    roleDefinitionId: openAiUserRoleDefinitionId
    roleAssignmentName: guid(subscription().id, azureOpenAiResourceGroupName, azureOpenAiResourceName, secureAppName, 'openai-user')
  }
}

output appServicePlanResourceId string = appServicePlan.outputs.appServicePlanId
output keyVaultUri string = keyVault.outputs.keyVaultUri
output insecureAppHostName string = insecureApp.outputs.defaultHostName
output secureAppHostName string = secureApp.outputs.defaultHostName
output insecureAppPrincipalId string = insecureApp.outputs.principalId
output secureAppPrincipalId string = secureApp.outputs.principalId
