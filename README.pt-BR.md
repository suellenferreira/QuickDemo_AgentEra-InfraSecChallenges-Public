# QuickDemo Agent Era InfraSec Challenges

Este repositório fornece um demo comparativo de segurança em Azure App Service com dois apps Python:

- insecure-app
- secure-app

## O que este demo mostra

- uso inseguro de API key e acesso excessivo a segredos
- uso seguro de Managed Identity, Entra ID e privilégio mínimo

## O que está incluído

- duas aplicações FastAPI
- módulos compartilhados para Azure OpenAI e Key Vault
- infraestrutura Bicep em infra/
- projeto azd (azure.yaml)
- scripts PowerShell de preflight, deploy, validação e cleanup

## Padrões seguros para publicação

- Comece por .env.example e crie seu .env local.
- Nunca publique .env nem arquivos com credenciais reais.
- Mantenha DEMO_UNSAFE_MODE=false, salvo quando precisar demonstrar o cenário inseguro.

## Início rápido (azd)

1. Crie o arquivo de ambiente local.

```powershell
Copy-Item .env.example .env
```

2. Preencha o .env com seus valores de subscription, resource groups e Azure OpenAI.

3. Sincronize o azd com o resource group de deploy definido no .env.

```powershell
.\scripts\06-sync-azd-environment.ps1 -EnvironmentFile .env
```

4. Execute o preflight.

```powershell
.\scripts\05-azure-validate-preflight.ps1 -EnvironmentFile .env
```

5. Faça deploy dos dois apps.

```powershell
azd deploy insecure-app
azd deploy secure-app
```

6. Valide o comportamento do demo.

```powershell
.\scripts\04-validate-demo.ps1 -EnvironmentFile .env
```

## Geração de parâmetros

O script suporta dois resource groups:

- AZURE_DEPLOY_RESOURCE_GROUP: onde os recursos do demo são implantados
- AZURE_OPENAI_RESOURCE_GROUP: onde está o recurso Azure OpenAI já existente

Se ambos forem o mesmo no seu ambiente, use o mesmo valor nas duas variáveis.

Regenere infra/main.parameters.json a partir de sample.env ou .env:

```powershell
.\scripts\00-generate-main-parameters.ps1
```

Para incluir valores de segredos do arquivo de ambiente (opcional):

```powershell
.\scripts\00-generate-main-parameters.ps1 -EnvironmentFile .env -IncludeSecretValues
```

## Fallback de acesso público do Key Vault (tenants restritos)

Se a atualização direta for bloqueada por policy:

1. Tente a atualização direta.

```powershell
az keyvault update --name <KEY_VAULT_NAME> --resource-group <DEPLOY_RESOURCE_GROUP> --public-network-access Enabled
```

2. Se houver bloqueio, crie uma policy exemption no escopo do vault (requer permissão de exemption) e tente novamente.

```powershell
$subscriptionId = '<SUBSCRIPTION_ID>'
$resourceGroupName = '<DEPLOY_RESOURCE_GROUP>'
$keyVaultName = '<KEY_VAULT_NAME>'
$vaultScope = "/subscriptions/$subscriptionId/resourceGroups/$resourceGroupName/providers/Microsoft.KeyVault/vaults/$keyVaultName"
$assignmentId = az policy assignment list --scope "/subscriptions/$subscriptionId/resourceGroups/$resourceGroupName" --query "[?contains(displayName, 'Key Vault') || contains(name, 'keyvault')].id | [0]" -o tsv

az policy exemption create --name kv-public-access-demo-exemption --display-name "Demo exemption for Key Vault public access" --policy-assignment $assignmentId --scope $vaultScope --exemption-category Waiver
az keyvault update --name $keyVaultName --resource-group $resourceGroupName --public-network-access Enabled
```

Se exemptions também forem bloqueadas, peça uma exemption temporária ao time de plataforma/segurança para o mesmo escopo do vault durante a janela do demo.

## Contraste de RBAC usado neste demo

- secure-app: Cognitive Services OpenAI User no Azure OpenAI + Key Vault Secrets User somente no AppConfigMessage.
- insecure-app: Key Vault Secrets User somente no OtherSecret (para demonstrar caminho inseguro).

## Comportamento atual do insecure-app

- O app sobe e demonstra exposição de API key/segredo isca.
- O /chat falha sem role de Azure OpenAI para a identidade do app.
- Ao conceder Cognitive Services OpenAI User, o /chat passa a funcionar imediatamente.
- Isso melhora acesso, mas não torna o app seguro.

## Notas

- AZURE_OPENAI_MODEL deve corresponder a um deployment real no seu recurso Azure OpenAI.
- O valor gpt-5.4 na documentação é placeholder.
