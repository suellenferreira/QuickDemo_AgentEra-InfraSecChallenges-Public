param(
	[string]$EnvironmentFile = "",
	[string]$AzdEnvironmentName = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'Import-DemoEnvironment.ps1')
$demoSettings = Import-DemoEnvironment -RepoRoot $repoRoot -EnvironmentFile $EnvironmentFile

$subscriptionId = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue '' -Names @('AZURE_SUBSCRIPTION_ID') -DefaultValue '00000000-0000-0000-0000-000000000000'
$deployResourceGroupName = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue '' -Names @('AZURE_DEPLOY_RESOURCE_GROUP', 'AZURE_RESOURCE_GROUP') -DefaultValue 'rg-agentsec-demo'
$location = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue '' -Names @('AZURE_LOCATION') -DefaultValue 'westus3'

Push-Location $repoRoot
try {
	if ($AzdEnvironmentName) {
		azd env select $AzdEnvironmentName | Out-Null
	}

	azd env set AZURE_SUBSCRIPTION_ID $subscriptionId | Out-Null
	azd env set AZURE_RESOURCE_GROUP $deployResourceGroupName | Out-Null
	azd env set AZURE_LOCATION $location | Out-Null

	Write-Host "AZD_ENV_SYNC_OK"
	Write-Host "AZURE_SUBSCRIPTION_ID=$subscriptionId"
	Write-Host "AZURE_RESOURCE_GROUP=$deployResourceGroupName"
	Write-Host "AZURE_LOCATION=$location"
}
finally {
	Pop-Location
}