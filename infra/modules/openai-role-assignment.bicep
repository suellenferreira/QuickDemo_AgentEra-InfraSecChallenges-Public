param azureOpenAiResourceName string
param principalId string
param roleDefinitionId string
param roleAssignmentName string

resource azureOpenAiAccount 'Microsoft.CognitiveServices/accounts@2023-05-01' existing = {
  name: azureOpenAiResourceName
}

resource openAiRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: roleAssignmentName
  scope: azureOpenAiAccount
  properties: {
    principalId: principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: roleDefinitionId
  }
}
