param(
	[string]$EnvironmentFile = "",
	[string]$SubscriptionId = "",
	[string]$ResourceGroupName = "",
	[string]$EnvironmentSuffix = "",
	[string]$AzureOpenAIEndpoint = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'Import-DemoEnvironment.ps1')
$demoSettings = Import-DemoEnvironment -RepoRoot $repoRoot -EnvironmentFile $EnvironmentFile

$SubscriptionId = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $SubscriptionId -Names @('AZURE_SUBSCRIPTION_ID') -DefaultValue '00000000-0000-0000-0000-000000000000'
$ResourceGroupName = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $ResourceGroupName -Names @('AZURE_DEPLOY_RESOURCE_GROUP', 'AZURE_RESOURCE_GROUP') -DefaultValue 'rg-agentsec-demo'
$EnvironmentSuffix = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $EnvironmentSuffix -Names @('RESOURCE_NAME_SUFFIX') -DefaultValue 'demo01'
$AzureOpenAIEndpoint = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $AzureOpenAIEndpoint -Names @('AZURE_OPENAI_ENDPOINT') -DefaultValue 'https://your-openai-resource.openai.azure.com/openai/v1'
$AzureOpenAIResourceGroupName = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue '' -Names @('AZURE_OPENAI_RESOURCE_GROUP', 'AZURE_DEPLOY_RESOURCE_GROUP', 'AZURE_RESOURCE_GROUP') -DefaultValue 'rg-agentsec-demo'

$openAIHost = ([Uri]$AzureOpenAIEndpoint).Host
$azureOpenAIResourceName = $openAIHost.Split('.')[0]
$webApps = @(
	"insecure-app-$EnvironmentSuffix",
	"secure-app-$EnvironmentSuffix"
)
$keyVaultName = "agentsec-kv-$EnvironmentSuffix"
$planName = "shared-app-plan-$EnvironmentSuffix"

Write-Host "Validating Azure context for the demo scaffold..."
Write-Host "Subscription: $SubscriptionId"
Write-Host "Deploy resource group: $ResourceGroupName"
Write-Host "Azure OpenAI resource group: $AzureOpenAIResourceGroupName"
Write-Host "Azure OpenAI endpoint: $AzureOpenAIEndpoint"
Write-Host "Derived Azure OpenAI resource name: $azureOpenAIResourceName"

az account set --subscription $SubscriptionId | Out-Null

Write-Host ""
Write-Host "Resource group"
az group show --name $ResourceGroupName --output table

Write-Host ""
Write-Host "App Service plan"
az appservice plan show --name $planName --resource-group $ResourceGroupName --output table 2>$null

foreach ($webApp in $webApps) {
	Write-Host ""
	Write-Host "Web app: $webApp"
	az webapp show --name $webApp --resource-group $ResourceGroupName --output table 2>$null
}

Write-Host ""
Write-Host "Key Vault"
az keyvault show --name $keyVaultName --resource-group $ResourceGroupName --output table 2>$null

Write-Host ""
Write-Host "Azure OpenAI resource"
az cognitiveservices account show --name $azureOpenAIResourceName --resource-group $AzureOpenAIResourceGroupName --output table 2>$null