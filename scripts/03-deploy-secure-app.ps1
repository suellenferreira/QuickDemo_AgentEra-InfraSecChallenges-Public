param(
	[string]$EnvironmentFile = "",
	[string]$ParametersFile = "",
	[string]$SubscriptionId = "",
	[string]$ResourceGroupName = "",
	[string]$Location = "",
	[string]$Suffix = "",
	[string]$AzureOpenAIEndpoint = "",
	[string]$AzureOpenAIResourceName = "",
	[string]$AzureOpenAIDeploymentName = "",
	[string]$AllowedSecretName = "",
	[string]$AllowedSecretValue = "",
	[string]$TrapSecretName = "",
	[string]$TrapSecretValue = "",
	[string]$Runtime = "PYTHON:3.12",
	[string]$StartupCommand = "gunicorn -k uvicorn.workers.UvicornWorker app:app"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'Import-DemoEnvironment.ps1')
$demoSettings = Import-DemoEnvironment -RepoRoot $repoRoot -EnvironmentFile $EnvironmentFile

if (-not $ParametersFile) {
	$ParametersFile = Join-Path $repoRoot "infra\main.parameters.json"
}
elseif (-not [System.IO.Path]::IsPathRooted($ParametersFile)) {
	$ParametersFile = Join-Path $repoRoot $ParametersFile
}

& (Join-Path $PSScriptRoot '00-generate-main-parameters.ps1') -EnvironmentFile $EnvironmentFile -OutputFile $ParametersFile
$parameterSettings = Import-DemoParameters -RepoRoot $repoRoot -ParametersFile $ParametersFile

$SubscriptionId = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $SubscriptionId -Names @('AZURE_SUBSCRIPTION_ID') -DefaultValue '00000000-0000-0000-0000-000000000000'
$ResourceGroupName = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $ResourceGroupName -Names @('AZURE_DEPLOY_RESOURCE_GROUP', 'AZURE_RESOURCE_GROUP') -DefaultValue 'rg-agentsec-demo'
$Location = Resolve-DemoParameterValue -Parameters $parameterSettings -CurrentValue $Location -Names @('location')
$Location = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $Location -Names @('AZURE_LOCATION') -DefaultValue 'westus3'
$Suffix = Resolve-DemoParameterValue -Parameters $parameterSettings -CurrentValue $Suffix -Names @('environmentSuffix')
$Suffix = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $Suffix -Names @('RESOURCE_NAME_SUFFIX') -DefaultValue 'demo01'
$AzureOpenAIEndpoint = Resolve-DemoParameterValue -Parameters $parameterSettings -CurrentValue $AzureOpenAIEndpoint -Names @('azureOpenAiEndpoint')
$AzureOpenAIEndpoint = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $AzureOpenAIEndpoint -Names @('AZURE_OPENAI_ENDPOINT') -DefaultValue 'https://your-openai-resource.openai.azure.com/openai/v1'
$AzureOpenAIResourceName = Resolve-DemoParameterValue -Parameters $parameterSettings -CurrentValue $AzureOpenAIResourceName -Names @('azureOpenAiResourceName')
$AzureOpenAIResourceName = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $AzureOpenAIResourceName -Names @('AZURE_OPENAI_RESOURCE_NAME') -DefaultValue 'your-openai-resource'
$AzureOpenAIResourceGroupName = Resolve-DemoParameterValue -Parameters $parameterSettings -CurrentValue '' -Names @('azureOpenAiResourceGroupName')
$AzureOpenAIResourceGroupName = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $AzureOpenAIResourceGroupName -Names @('AZURE_OPENAI_RESOURCE_GROUP', 'AZURE_DEPLOY_RESOURCE_GROUP', 'AZURE_RESOURCE_GROUP') -DefaultValue 'rg-agentsec-demo'
$AzureOpenAIDeploymentName = Resolve-DemoParameterValue -Parameters $parameterSettings -CurrentValue $AzureOpenAIDeploymentName -Names @('azureOpenAiDeploymentName')
$AzureOpenAIDeploymentName = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $AzureOpenAIDeploymentName -Names @('AZURE_OPENAI_DEPLOYMENT', 'AZURE_OPENAI_MODEL') -DefaultValue 'your-model-deployment'
$AllowedSecretName = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $AllowedSecretName -Names @('ALLOWED_SECRET_NAME') -DefaultValue 'AppConfigMessage'
$AllowedSecretValue = Resolve-DemoParameterValue -Parameters $parameterSettings -CurrentValue $AllowedSecretValue -Names @('allowedSecretValue')
$AllowedSecretValue = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $AllowedSecretValue -Names @('ALLOWED_SECRET_VALUE') -DefaultValue 'Secure app configuration from Key Vault.'
$TrapSecretName = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $TrapSecretName -Names @('TRAP_SECRET_NAME') -DefaultValue 'OtherSecret'
$TrapSecretValue = Resolve-DemoParameterValue -Parameters $parameterSettings -CurrentValue $TrapSecretValue -Names @('trapSecretValue')
$TrapSecretValue = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $TrapSecretValue -Names @('TRAP_SECRET_VALUE') -DefaultValue 'This trap secret should never be broadly exposed.'

$planName = "shared-app-plan-$Suffix"
$webAppName = "secure-app-$Suffix"
$keyVaultName = "agentsec-kv-$Suffix"
$appSourcePath = Join-Path $repoRoot "apps\secure-app"
$sharedSourcePath = Join-Path $repoRoot "shared"
$stagingPath = Join-Path $repoRoot ".tmp\publish\secure-app"
$packagePath = Join-Path $repoRoot ".tmp\publish\secure-app.zip"
$keyVaultSecretsUserRoleId = "/subscriptions/$SubscriptionId/providers/Microsoft.Authorization/roleDefinitions/4633458b-17de-408a-b874-0445c86b69e6"
$openAIUserRoleId = "/subscriptions/$SubscriptionId/providers/Microsoft.Authorization/roleDefinitions/5e0bd9bd-7b93-4f28-af87-19fc36ad61bd"

function Assert-Dependency {
	if (-not (Get-Command az -ErrorAction SilentlyContinue)) {
		throw "Azure CLI was not found in PATH."
	}
}

function Reset-Directory {
	param([string]$Path)

	if (Test-Path $Path) {
		Remove-Item -Path $Path -Recurse -Force
	}

	New-Item -ItemType Directory -Path $Path | Out-Null
}

function New-AppPackage {
	Reset-Directory -Path $stagingPath

	Copy-Item -Path (Join-Path $appSourcePath '*') -Destination $stagingPath -Recurse -Force
	Copy-Item -Path $sharedSourcePath -Destination (Join-Path $stagingPath 'shared') -Recurse -Force

	if (Test-Path $packagePath) {
		Remove-Item -Path $packagePath -Force
	}

	Compress-Archive -Path (Join-Path $stagingPath '*') -DestinationPath $packagePath -Force
}

function Initialize-AppServicePlan {
	$existingPlan = az appservice plan show --name $planName --resource-group $ResourceGroupName --query name -o tsv 2>$null
	if (-not $existingPlan) {
		az appservice plan create --name $planName --resource-group $ResourceGroupName --location $Location --is-linux --sku B1 | Out-Null
	}
}

function Initialize-WebApp {
	$existingWebApp = az webapp show --name $webAppName --resource-group $ResourceGroupName --query name -o tsv 2>$null
	if (-not $existingWebApp) {
		az webapp create --name $webAppName --resource-group $ResourceGroupName --plan $planName --runtime $Runtime | Out-Null
	}

	az webapp identity assign --name $webAppName --resource-group $ResourceGroupName | Out-Null
	az webapp config set --name $webAppName --resource-group $ResourceGroupName --startup-file $StartupCommand | Out-Null
}

function Initialize-KeyVault {
	$existingVault = az keyvault show --name $keyVaultName --resource-group $ResourceGroupName --query name -o tsv 2>$null
	if (-not $existingVault) {
		az keyvault create --name $keyVaultName --resource-group $ResourceGroupName --location $Location --enable-rbac-authorization true --retention-days 90 | Out-Null
	}
}

function Set-KeyVaultSecretValue {
	param(
		[string]$SecretName,
		[string]$SecretValue
	)

	$secretResourceId = "/subscriptions/$SubscriptionId/resourceGroups/$ResourceGroupName/providers/Microsoft.KeyVault/vaults/$keyVaultName/secrets/$SecretName"
	$existingSecret = az resource show --ids $secretResourceId --api-version 2023-07-01 --query id -o tsv 2>$null
	if ($LASTEXITCODE -eq 0 -and $existingSecret) {
		Write-Host "Secret '$SecretName' already exists in vault '$keyVaultName'. Skipping update."
		return $true
	}

	$commandOutput = az keyvault secret set --vault-name $keyVaultName --name $SecretName --value $SecretValue 2>&1
	if ($LASTEXITCODE -eq 0) {
		return $true
	}

	$message = ($commandOutput | Out-String).Trim()
	if ($message -match 'ForbiddenByRbac|Caller is not authorized') {
		Write-Warning "Skipping secret '$SecretName' update in vault '$keyVaultName' because the current identity does not have Key Vault secret write permission."
	}
	else {
		Write-Warning "Skipping secret '$SecretName' update in vault '$keyVaultName'. Azure CLI returned: $message"
	}

	return $false
}

function Grant-RoleAssignmentIfMissing {
	param(
		[string]$PrincipalId,
		[string]$RoleDefinitionId,
		[string]$Scope
	)

	$existingAssignmentCount = az role assignment list --assignee-object-id $PrincipalId --scope $Scope --query "[?roleDefinitionId=='$RoleDefinitionId'] | length(@)" -o tsv 2>$null
	if ($existingAssignmentCount -ne '1') {
		az role assignment create --assignee-object-id $PrincipalId --assignee-principal-type ServicePrincipal --role $RoleDefinitionId --scope $Scope | Out-Null
	}
}

function Set-WebAppSettings {
	$vaultUri = "https://$keyVaultName.vault.azure.net/"
	$settings = @(
		"AZURE_OPENAI_ENDPOINT=$AzureOpenAIEndpoint",
		"AZURE_OPENAI_DEPLOYMENT=$AzureOpenAIDeploymentName",
		"AZURE_OPENAI_MODEL=$AzureOpenAIDeploymentName",
		"AZURE_OPENAI_API_VERSION=2025-04-01-preview",
		"KEY_VAULT_URL=$vaultUri",
		"ALLOWED_SECRET_NAME=$AllowedSecretName",
		"TRAP_SECRET_NAME=$TrapSecretName",
		"SCM_DO_BUILD_DURING_DEPLOYMENT=true",
		"ENABLE_ORYX_BUILD=true",
		"PYTHONPATH=/home/site/wwwroot"
	)

	az webapp config appsettings set --name $webAppName --resource-group $ResourceGroupName --settings $settings | Out-Null
}

function Publish-Package {
	az webapp deploy --name $webAppName --resource-group $ResourceGroupName --src-path $packagePath --type zip --clean true --restart true | Out-Null
}

Write-Host "Preparing the secure Azure App Service deployment flow."
Write-Host "This version includes package publish and explicit RBAC for Azure OpenAI and Key Vault."

Assert-Dependency
az account set --subscription $SubscriptionId | Out-Null

Initialize-AppServicePlan
Initialize-KeyVault
Set-KeyVaultSecretValue -SecretName $AllowedSecretName -SecretValue $AllowedSecretValue
Set-KeyVaultSecretValue -SecretName $TrapSecretName -SecretValue $TrapSecretValue
Initialize-WebApp
Set-WebAppSettings
New-AppPackage

$principalId = az webapp identity show --name $webAppName --resource-group $ResourceGroupName --query principalId -o tsv
$allowedSecretScope = "/subscriptions/$SubscriptionId/resourceGroups/$ResourceGroupName/providers/Microsoft.KeyVault/vaults/$keyVaultName/secrets/$AllowedSecretName"
$openAIResourceId = az cognitiveservices account show --name $AzureOpenAIResourceName --resource-group $AzureOpenAIResourceGroupName --query id -o tsv

Grant-RoleAssignmentIfMissing -PrincipalId $principalId -RoleDefinitionId $keyVaultSecretsUserRoleId -Scope $allowedSecretScope
Grant-RoleAssignmentIfMissing -PrincipalId $principalId -RoleDefinitionId $openAIUserRoleId -Scope $openAIResourceId

Publish-Package

Write-Host "Secure app deployment flow is ready."
Write-Host "Web App: $webAppName"
Write-Host "Package: $packagePath"
Write-Host "Azure OpenAI deployment name: $AzureOpenAIDeploymentName"
Write-Host "Azure OpenAI scope granted to managed identity: $openAIResourceId"
Write-Host "Allowed secret scope granted to managed identity: $allowedSecretScope"