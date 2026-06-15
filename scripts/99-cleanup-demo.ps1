param(
    [string]$EnvironmentFile = "",
    [string]$SubscriptionId = "",
    [string]$ResourceGroupName = "",
    [string]$Suffix = "",
    [string]$Location = "",
    [switch]$PurgeDeletedKeyVault
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'Import-DemoEnvironment.ps1')
$demoSettings = Import-DemoEnvironment -RepoRoot $repoRoot -EnvironmentFile $EnvironmentFile

$SubscriptionId = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $SubscriptionId -Names @('AZURE_SUBSCRIPTION_ID') -DefaultValue '00000000-0000-0000-0000-000000000000'
$ResourceGroupName = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $ResourceGroupName -Names @('AZURE_DEPLOY_RESOURCE_GROUP', 'AZURE_RESOURCE_GROUP') -DefaultValue 'rg-agentsec-demo'
$Suffix = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $Suffix -Names @('RESOURCE_NAME_SUFFIX') -DefaultValue 'demo01'
$Location = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $Location -Names @('AZURE_LOCATION') -DefaultValue 'westus3'

$webApps = @(
    "insecure-app-$Suffix",
    "secure-app-$Suffix"
)

$planName = "shared-app-plan-$Suffix"
$keyVaultName = "agentsec-kv-$Suffix"

Write-Host "Review the following cleanup targets before execution:"
$webApps | ForEach-Object { Write-Host "- Web App: $_" }
Write-Host "- App Service Plan: $planName"
Write-Host "- Key Vault: $keyVaultName"

az account set --subscription $SubscriptionId | Out-Null

foreach ($webApp in $webApps) {
    $existingWebApp = az webapp show --name $webApp --resource-group $ResourceGroupName --query name -o tsv 2>$null
    if ($existingWebApp) {
        az webapp delete --name $webApp --resource-group $ResourceGroupName
    }
}

$existingPlan = az appservice plan show --name $planName --resource-group $ResourceGroupName --query name -o tsv 2>$null
if ($existingPlan) {
    az appservice plan delete --name $planName --resource-group $ResourceGroupName --yes
}

$existingVault = az keyvault show --name $keyVaultName --resource-group $ResourceGroupName --query name -o tsv 2>$null
if ($existingVault) {
    az keyvault delete --name $keyVaultName --resource-group $ResourceGroupName
}

if ($PurgeDeletedKeyVault) {
    az keyvault purge --name $keyVaultName --location $Location
}