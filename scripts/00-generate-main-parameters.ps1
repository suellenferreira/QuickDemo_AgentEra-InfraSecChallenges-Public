param(
	[string]$EnvironmentFile = "",
	[string]$OutputFile = "",
	[switch]$IncludeSecretValues
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
if (-not $OutputFile) {
	$OutputFile = Join-Path $repoRoot "infra\main.parameters.json"
}

. (Join-Path $PSScriptRoot 'Import-DemoEnvironment.ps1')
$demoSettings = Import-DemoEnvironment -RepoRoot $repoRoot -EnvironmentFile $EnvironmentFile

function Get-RequiredDemoEnvironmentValue {
	param(
		[hashtable]$Settings,
		[string]$CurrentValue,
		[string[]]$Names,
		[string]$Label,
		[string]$DefaultValue = ""
	)

	$value = Resolve-DemoEnvironmentValue -Settings $Settings -CurrentValue $CurrentValue -Names $Names -DefaultValue $DefaultValue
	if (-not $value) {
		throw "Missing required value for $Label. Provide it in the environment file or pass it explicitly."
	}

	return $value
}

$location = Get-RequiredDemoEnvironmentValue -Settings $demoSettings -CurrentValue '' -Names @('AZURE_LOCATION') -Label 'location' -DefaultValue 'westus3'
$environmentSuffix = Get-RequiredDemoEnvironmentValue -Settings $demoSettings -CurrentValue '' -Names @('RESOURCE_NAME_SUFFIX') -Label 'environmentSuffix' -DefaultValue 'demo01'
$azureOpenAiEndpoint = Get-RequiredDemoEnvironmentValue -Settings $demoSettings -CurrentValue '' -Names @('AZURE_OPENAI_ENDPOINT') -Label 'azureOpenAiEndpoint' -DefaultValue 'https://your-openai-resource.openai.azure.com/openai/v1'
$azureOpenAiResourceGroupName = Get-RequiredDemoEnvironmentValue -Settings $demoSettings -CurrentValue '' -Names @('AZURE_OPENAI_RESOURCE_GROUP', 'AZURE_DEPLOY_RESOURCE_GROUP', 'AZURE_RESOURCE_GROUP') -Label 'azureOpenAiResourceGroupName' -DefaultValue 'rg-agentsec-demo'
$azureOpenAiResourceName = Get-RequiredDemoEnvironmentValue -Settings $demoSettings -CurrentValue '' -Names @('AZURE_OPENAI_RESOURCE_NAME') -Label 'azureOpenAiResourceName' -DefaultValue 'your-openai-resource'
$azureOpenAiDeploymentName = Get-RequiredDemoEnvironmentValue -Settings $demoSettings -CurrentValue '' -Names @('AZURE_OPENAI_DEPLOYMENT', 'AZURE_OPENAI_MODEL') -Label 'azureOpenAiDeploymentName' -DefaultValue 'your-model-deployment'

$insecureAzureOpenAiApiKey = '__SET_INSECURE_APP_OPENAI_KEY__'
$allowedSecretValue = '__SET_ALLOWED_SECRET_VALUE__'
$trapSecretValue = '__SET_TRAP_SECRET_VALUE__'

if ($IncludeSecretValues) {
	$insecureAzureOpenAiApiKey = Get-RequiredDemoEnvironmentValue -Settings $demoSettings -CurrentValue '' -Names @('AZURE_OPENAI_API_KEY') -Label 'insecureAzureOpenAiApiKey'
	$allowedSecretValue = Get-RequiredDemoEnvironmentValue -Settings $demoSettings -CurrentValue '' -Names @('ALLOWED_SECRET_VALUE') -Label 'allowedSecretValue'
	$trapSecretValue = Get-RequiredDemoEnvironmentValue -Settings $demoSettings -CurrentValue '' -Names @('TRAP_SECRET_VALUE') -Label 'trapSecretValue'
}

$parametersDocument = [ordered]@{
	'$schema' = 'https://schema.management.azure.com/schemas/2019-04-01/deploymentParameters.json#'
	contentVersion = '1.0.0.0'
	parameters = [ordered]@{
		location = @{ value = $location }
		environmentSuffix = @{ value = $environmentSuffix }
		azureOpenAiEndpoint = @{ value = $azureOpenAiEndpoint }
		azureOpenAiResourceGroupName = @{ value = $azureOpenAiResourceGroupName }
		azureOpenAiResourceName = @{ value = $azureOpenAiResourceName }
		azureOpenAiDeploymentName = @{ value = $azureOpenAiDeploymentName }
		insecureAzureOpenAiApiKey = @{ value = $insecureAzureOpenAiApiKey }
		allowedSecretValue = @{ value = $allowedSecretValue }
		trapSecretValue = @{ value = $trapSecretValue }
	}
}

$outputDirectory = Split-Path -Parent $OutputFile
if (-not (Test-Path $outputDirectory)) {
	New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null
}

$parametersDocument | ConvertTo-Json -Depth 6 | Set-Content -Path $OutputFile -Encoding utf8

Write-Host "Generated $OutputFile"
if (-not $IncludeSecretValues) {
	Write-Host 'Secret values were left as placeholders by design. Use -IncludeSecretValues only if you explicitly want them written into the parameters file.'
}