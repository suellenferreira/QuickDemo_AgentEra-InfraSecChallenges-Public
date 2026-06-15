param(
	[string]$EnvironmentFile = "",
	[string]$ParametersFile = "",
	[string]$SubscriptionId = "",
	[string]$ResourceGroupName = "",
	[string]$AzureOpenAIResourceName = "",
	[string]$ExpectedAzureOpenAIDeploymentName = "",
	[switch]$SkipAzureReadOnlyChecks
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

$parameterGeneratorScript = Join-Path $PSScriptRoot '00-generate-main-parameters.ps1'
$parameterSettings = @{}

$SubscriptionId = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $SubscriptionId -Names @('AZURE_SUBSCRIPTION_ID') -DefaultValue '00000000-0000-0000-0000-000000000000'
$ResourceGroupName = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $ResourceGroupName -Names @('AZURE_DEPLOY_RESOURCE_GROUP', 'AZURE_RESOURCE_GROUP') -DefaultValue 'rg-agentsec-demo'
$AzureOpenAIResourceGroupName = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue '' -Names @('AZURE_OPENAI_RESOURCE_GROUP', 'AZURE_DEPLOY_RESOURCE_GROUP', 'AZURE_RESOURCE_GROUP') -DefaultValue 'rg-agentsec-demo'
$AzureOpenAIResourceName = Resolve-DemoParameterValue -Parameters $parameterSettings -CurrentValue $AzureOpenAIResourceName -Names @('azureOpenAiResourceName')
$AzureOpenAIResourceName = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $AzureOpenAIResourceName -Names @('AZURE_OPENAI_RESOURCE_NAME') -DefaultValue 'your-openai-resource'
$ExpectedAzureOpenAIDeploymentName = Resolve-DemoParameterValue -Parameters $parameterSettings -CurrentValue $ExpectedAzureOpenAIDeploymentName -Names @('azureOpenAiDeploymentName')
$ExpectedAzureOpenAIDeploymentName = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $ExpectedAzureOpenAIDeploymentName -Names @('AZURE_OPENAI_DEPLOYMENT', 'AZURE_OPENAI_MODEL') -DefaultValue 'your-model-deployment'

function Test-PowerShellParse {
	param(
		[string]$Path
	)

	[System.Management.Automation.Language.Token[]]$tokens = $null
	[System.Management.Automation.Language.ParseError[]]$parseErrors = $null
	[System.Management.Automation.Language.Parser]::ParseFile($Path, [ref]$tokens, [ref]$parseErrors) | Out-Null

	if ($parseErrors.Count -gt 0) {
		$messages = $parseErrors | ForEach-Object {
			"{0}:{1} {2}" -f $_.Extent.StartLineNumber, $_.Extent.StartColumnNumber, $_.Message
		}
		throw "PowerShell parse failed for $Path`n$($messages -join "`n")"
	}
}

Push-Location $repoRoot
try {
	Write-Host "[1/5] Regenerating infra/main.parameters.json from the environment file"
	& $parameterGeneratorScript -EnvironmentFile $EnvironmentFile -OutputFile $ParametersFile
	$parameterSettings = Import-DemoParameters -RepoRoot $repoRoot -ParametersFile $ParametersFile
	$AzureOpenAIResourceGroupName = Resolve-DemoParameterValue -Parameters $parameterSettings -CurrentValue $AzureOpenAIResourceGroupName -Names @('azureOpenAiResourceGroupName')
	$AzureOpenAIResourceName = Resolve-DemoParameterValue -Parameters $parameterSettings -CurrentValue $AzureOpenAIResourceName -Names @('azureOpenAiResourceName')
	$ExpectedAzureOpenAIDeploymentName = Resolve-DemoParameterValue -Parameters $parameterSettings -CurrentValue $ExpectedAzureOpenAIDeploymentName -Names @('azureOpenAiDeploymentName')

	Write-Host "[2/5] Compiling Bicep template"
	az bicep build --file ".\infra\main.bicep" | Out-Null

	Write-Host "[3/5] Parsing deployment and validation scripts"
	Test-PowerShellParse -Path (Join-Path $repoRoot "scripts\00-generate-main-parameters.ps1")
	Test-PowerShellParse -Path (Join-Path $repoRoot "scripts\02-deploy-insecure-app.ps1")
	Test-PowerShellParse -Path (Join-Path $repoRoot "scripts\03-deploy-secure-app.ps1")
	Test-PowerShellParse -Path (Join-Path $repoRoot "scripts\04-validate-demo.ps1")
	Test-PowerShellParse -Path (Join-Path $repoRoot "scripts\99-cleanup-demo.ps1")

	Write-Host "[4/5] Verifying validation artifacts exist"
	$requiredPaths = @(
		".azure\deployment-plan.md",
		"azure.yaml",
		"infra\main.bicep",
		"infra\main.parameters.json",
		"sample.env"
	)

	foreach ($relativePath in $requiredPaths) {
		if (-not (Test-Path (Join-Path $repoRoot $relativePath))) {
			throw "Required validation artifact missing: $relativePath"
		}
	}

	if (-not $SkipAzureReadOnlyChecks) {
		Write-Host "[5/5] Confirming Azure OpenAI deployment name with a read-only Azure query"
		$deploymentsJson = az cognitiveservices account deployment list `
			--resource-group $AzureOpenAIResourceGroupName `
			--name $AzureOpenAIResourceName `
			--subscription $SubscriptionId `
			--query "[].name" `
			-o json

		$deploymentNames = $deploymentsJson | ConvertFrom-Json
		if ($ExpectedAzureOpenAIDeploymentName -notin $deploymentNames) {
			throw "Expected Azure OpenAI deployment '$ExpectedAzureOpenAIDeploymentName' was not found. Available deployments: $($deploymentNames -join ', ')"
		}
	}

	Write-Host "AZURE_VALIDATE_PREFLIGHT_OK"
}
finally {
	Pop-Location
}