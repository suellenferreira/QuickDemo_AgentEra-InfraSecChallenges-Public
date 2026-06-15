# Demo Flow

## Fast path

1. Validate Azure context and resource discovery.
2. Confirm the Azure OpenAI deployment name in AZURE_OPENAI_MODEL.
3. Run preflight validation.
4. Deploy insecure-app and demonstrate:
   - exposed API key
   - readable trap secret
   - /chat failure without Azure OpenAI RBAC
5. Deploy secure-app and demonstrate:
   - Entra ID-based Azure OpenAI access
   - allowed secret access only
   - blocked trap secret access
6. Run validation script.
7. Clean up resources.

## Optional live RBAC fix for insecure-app /chat

Use this presenter step to show how RBAC changes runtime behavior without redeploy.

### Grant role

```powershell
$subscriptionId = '<SUBSCRIPTION_ID>'
$resourceGroupName = '<DEPLOY_RESOURCE_GROUP>'
$openAiResourceGroupName = '<OPENAI_RESOURCE_GROUP>'
$openAiResourceName = '<OPENAI_RESOURCE_NAME>'
$insecureAppName = '<INSECURE_APP_NAME>'

$principalId = az webapp identity show `
   --name $insecureAppName `
   --resource-group $resourceGroupName `
   --query principalId -o tsv

$openAiScope = az cognitiveservices account show `
   --name $openAiResourceName `
   --resource-group $openAiResourceGroupName `
   --query id -o tsv

az role assignment create `
   --assignee-object-id $principalId `
   --assignee-principal-type ServicePrincipal `
   --role "Cognitive Services OpenAI User" `
   --scope $openAiScope
```

### Validate immediately

```powershell
$body = @{ prompt = 'Reply with exactly: chat-ok' } | ConvertTo-Json
Invoke-WebRequest 'https://<INSECURE_APP_NAME>.azurewebsites.net/chat' `
   -Method POST `
   -ContentType 'application/json' `
   -Body $body `
   -UseBasicParsing
```

### Roll back role assignment

```powershell
$subscriptionId = '<SUBSCRIPTION_ID>'
$resourceGroupName = '<DEPLOY_RESOURCE_GROUP>'
$openAiResourceGroupName = '<OPENAI_RESOURCE_GROUP>'
$openAiResourceName = '<OPENAI_RESOURCE_NAME>'
$insecureAppName = '<INSECURE_APP_NAME>'

$principalId = az webapp identity show `
   --name $insecureAppName `
   --resource-group $resourceGroupName `
   --query principalId -o tsv

$openAiScope = az cognitiveservices account show `
   --name $openAiResourceName `
   --resource-group $openAiResourceGroupName `
   --query id -o tsv

az role assignment delete `
   --assignee-object-id $principalId `
   --role "Cognitive Services OpenAI User" `
   --scope $openAiScope
```

## Validation commands

- Protected baseline (insecure /chat not required):

```powershell
.\scripts\04-validate-demo.ps1 -DisableInsecureChatCheck
```

- After temporary RBAC grant (insecure /chat required):

```powershell
.\scripts\04-validate-demo.ps1
```
