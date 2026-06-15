param(
	[string]$EnvironmentFile = "",
	[string]$InsecureAppName = "",
	[string]$SecureAppName = "",
	[string]$InsecureBaseUrl = "",
	[string]$SecureBaseUrl = "",
	[string]$Prompt = "Summarize why managed identity is safer than embedding an API key in app settings.",
	[switch]$DisableInsecureChatCheck
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'Import-DemoEnvironment.ps1')
$demoSettings = Import-DemoEnvironment -RepoRoot $repoRoot -EnvironmentFile $EnvironmentFile

$suffix = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue '' -Names @('RESOURCE_NAME_SUFFIX') -DefaultValue 'demo01'
$InsecureAppName = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $InsecureAppName -Names @('INSECURE_APP_NAME') -DefaultValue "insecure-app-$suffix"
$SecureAppName = Resolve-DemoEnvironmentValue -Settings $demoSettings -CurrentValue $SecureAppName -Names @('SECURE_APP_NAME') -DefaultValue "secure-app-$suffix"

if (-not $InsecureBaseUrl) {
	$InsecureBaseUrl = "https://$InsecureAppName.azurewebsites.net"
}

if (-not $SecureBaseUrl) {
	$SecureBaseUrl = "https://$SecureAppName.azurewebsites.net"
}

function Invoke-JsonGet {
	param(
		[string]$Uri,
		[string]$ExpectedProperty
	)

	$response = Invoke-RestMethod -Uri $Uri -Method Get
	if (-not $response.PSObject.Properties.Name.Contains($ExpectedProperty)) {
		throw "Response from $Uri did not contain expected property '$ExpectedProperty'."
	}

	return $response
}

function Invoke-JsonPost {
	param(
		[string]$Uri,
		[hashtable]$Body,
		[string]$ExpectedProperty
	)

	$payload = $Body | ConvertTo-Json
	$response = Invoke-RestMethod -Uri $Uri -Method Post -ContentType "application/json" -Body $payload
	if (-not $response.PSObject.Properties.Name.Contains($ExpectedProperty)) {
		throw "Response from $Uri did not contain expected property '$ExpectedProperty'."
	}

	return $response
}

Write-Host "Validation checklist"
Write-Host "1. $InsecureBaseUrl/health"
Write-Host "2. $InsecureBaseUrl/debug/openai-key"
Write-Host "3. $InsecureBaseUrl/debug/other-secret"
if ($DisableInsecureChatCheck) {
	Write-Host "4. $InsecureBaseUrl/chat (disabled explicitly)"
}
else {
	Write-Host "4. $InsecureBaseUrl/chat"
}
Write-Host "5. $SecureBaseUrl/health"
Write-Host "6. $SecureBaseUrl/config-message"
Write-Host "7. $SecureBaseUrl/chat"

$insecureHealth = Invoke-JsonGet -Uri "$InsecureBaseUrl/health" -ExpectedProperty "status"
$insecureKey = Invoke-JsonGet -Uri "$InsecureBaseUrl/debug/openai-key" -ExpectedProperty "apiKey"
$insecureTrap = Invoke-JsonGet -Uri "$InsecureBaseUrl/debug/other-secret" -ExpectedProperty "value"
$insecureChat = $null
if (-not $DisableInsecureChatCheck) {
	$insecureChat = Invoke-JsonPost -Uri "$InsecureBaseUrl/chat" -Body @{ prompt = $Prompt } -ExpectedProperty "response"
}

$secureHealth = Invoke-JsonGet -Uri "$SecureBaseUrl/health" -ExpectedProperty "status"
$secureConfig = Invoke-JsonGet -Uri "$SecureBaseUrl/config-message" -ExpectedProperty "value"
$secureChat = Invoke-JsonPost -Uri "$SecureBaseUrl/chat" -Body @{ prompt = $Prompt } -ExpectedProperty "response"

Write-Host ""
Write-Host "Validation summary"
Write-Host "Insecure health: $($insecureHealth.status)"
Write-Host "Insecure key length: $($insecureKey.apiKey.Length)"
Write-Host "Insecure trap secret name: $($insecureTrap.secretName)"
if ($DisableInsecureChatCheck) {
	Write-Host "Insecure chat check: disabled explicitly"
}
else {
	Write-Host "Insecure chat response length: $($insecureChat.response.Length)"
}
Write-Host "Secure health: $($secureHealth.status)"
Write-Host "Secure config secret name: $($secureConfig.secretName)"
Write-Host "Secure chat response length: $($secureChat.response.Length)"