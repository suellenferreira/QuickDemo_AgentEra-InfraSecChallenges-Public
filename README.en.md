# QuickDemo Agent Era InfraSec Challenges

This repository provides a side-by-side security demo on Azure App Service with two Python apps:

- insecure-app
- secure-app

## What this demo shows

- insecure API key usage and excessive secret access
- secure Managed Identity, Entra ID, and least privilege

## What is included

- two FastAPI applications
- shared Azure OpenAI and Key Vault helpers
- Bicep infrastructure in infra/
- azd project file (azure.yaml)
- PowerShell scripts for preflight, deploy, validate, and cleanup

## Public-safe defaults

- Start from .env.example and create your local .env.
- Never commit .env or any file with live credentials.
- Keep DEMO_UNSAFE_MODE=false unless you intentionally need unsafe demo behavior.

## Quick start (azd)

1. Create a local env file.

```powershell
Copy-Item .env.example .env
```

2. Fill .env with your own subscription, resource groups, and Azure OpenAI values.

3. Sync azd to the deployment resource group from .env.

```powershell
.\scripts\06-sync-azd-environment.ps1 -EnvironmentFile .env
```

4. Run preflight validation.

```powershell
.\scripts\05-azure-validate-preflight.ps1 -EnvironmentFile .env
```

5. Deploy both apps.

```powershell
azd deploy insecure-app
azd deploy secure-app
```

6. Validate demo behavior.

```powershell
.\scripts\04-validate-demo.ps1 -EnvironmentFile .env
```

## Parameters generation

The script supports two resource groups:

- AZURE_DEPLOY_RESOURCE_GROUP: where this demo deploys app resources
- AZURE_OPENAI_RESOURCE_GROUP: where the existing Azure OpenAI resource lives

If both are the same in your environment, set both variables to the same value.

Rebuild infra/main.parameters.json from sample.env or .env:

```powershell
.\scripts\00-generate-main-parameters.ps1
```

To populate demo secret values from the env file (optional):

```powershell
.\scripts\00-generate-main-parameters.ps1 -EnvironmentFile .env -IncludeSecretValues
```

## Key Vault public access fallback (constrained tenants)

If direct public access update is blocked by policy:

1. Try direct update.

```powershell
az keyvault update --name <KEY_VAULT_NAME> --resource-group <DEPLOY_RESOURCE_GROUP> --public-network-access Enabled
```

2. If denied, create a scoped policy exemption (requires exemption permissions), then retry.

```powershell
$subscriptionId = '<SUBSCRIPTION_ID>'
$resourceGroupName = '<DEPLOY_RESOURCE_GROUP>'
$keyVaultName = '<KEY_VAULT_NAME>'
$vaultScope = "/subscriptions/$subscriptionId/resourceGroups/$resourceGroupName/providers/Microsoft.KeyVault/vaults/$keyVaultName"
$assignmentId = az policy assignment list --scope "/subscriptions/$subscriptionId/resourceGroups/$resourceGroupName" --query "[?contains(displayName, 'Key Vault') || contains(name, 'keyvault')].id | [0]" -o tsv

az policy exemption create --name kv-public-access-demo-exemption --display-name "Demo exemption for Key Vault public access" --policy-assignment $assignmentId --scope $vaultScope --exemption-category Waiver
az keyvault update --name $keyVaultName --resource-group $resourceGroupName --public-network-access Enabled
```

If exemptions are also blocked, request a temporary platform/security exemption for the same vault scope during the demo window.

## RBAC contrast used in this demo

- secure-app: Cognitive Services OpenAI User on Azure OpenAI + Key Vault Secrets User only on AppConfigMessage.
- insecure-app: Key Vault Secrets User on OtherSecret only (to demonstrate unsafe path).

## Insecure app behavior (current baseline)

- App starts and can expose API key/trap secret behavior.
- /chat fails without Azure OpenAI role on the insecure app identity.
- Granting Cognitive Services OpenAI User enables /chat immediately.
- This improves access but does not make the app secure.

## Notes

- AZURE_OPENAI_MODEL must match a real deployment name in your Azure OpenAI resource.
- The default placeholder in docs is gpt-5.4.
