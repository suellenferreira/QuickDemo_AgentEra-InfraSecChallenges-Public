function Import-DemoEnvironment {
	param(
		[string]$RepoRoot,
		[string]$EnvironmentFile = ""
	)

	$candidatePaths = @()
	if ($EnvironmentFile) {
		if ([System.IO.Path]::IsPathRooted($EnvironmentFile)) {
			$candidatePaths += $EnvironmentFile
		}
		else {
			$candidatePaths += (Join-Path $RepoRoot $EnvironmentFile)
		}
	}

	$candidatePaths += (Join-Path $RepoRoot ".env")
	$candidatePaths += (Join-Path $RepoRoot "sample.env")

	$settings = @{}
	$resolvedPath = $candidatePaths | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
	if (-not $resolvedPath) {
		return $settings
	}

	foreach ($line in Get-Content -Path $resolvedPath) {
		if ([string]::IsNullOrWhiteSpace($line)) {
			continue
		}

		$trimmedLine = $line.Trim()
		if ($trimmedLine.StartsWith('#')) {
			continue
		}

		$parts = $line -split '=', 2
		if ($parts.Count -ne 2) {
			continue
		}

		$key = $parts[0].Trim()
		$value = $parts[1].Trim()
		if ($key) {
			$settings[$key] = $value
		}
	}

	return $settings
}

function Resolve-DemoEnvironmentValue {
	param(
		[hashtable]$Settings,
		[string]$CurrentValue,
		[string[]]$Names,
		[string]$DefaultValue = ""
	)

	if ($CurrentValue) {
		return $CurrentValue
	}

	foreach ($name in $Names) {
		if ($Settings.ContainsKey($name) -and $Settings[$name]) {
			return $Settings[$name]
		}
	}

	return $DefaultValue
}

function Import-DemoParameters {
	param(
		[string]$RepoRoot,
		[string]$ParametersFile = ""
	)

	if (-not $ParametersFile) {
		$ParametersFile = Join-Path $RepoRoot "infra\main.parameters.json"
	}
	elseif (-not [System.IO.Path]::IsPathRooted($ParametersFile)) {
		$ParametersFile = Join-Path $RepoRoot $ParametersFile
	}

	$parameters = @{}
	if (-not (Test-Path $ParametersFile)) {
		return $parameters
	}

	$json = Get-Content -Path $ParametersFile -Raw | ConvertFrom-Json
	if (-not $json.parameters) {
		return $parameters
	}

	foreach ($property in $json.parameters.PSObject.Properties) {
		if ($null -ne $property.Value -and $property.Value.PSObject.Properties.Name -contains 'value') {
			$parameters[$property.Name] = [string]$property.Value.value
		}
	}

	return $parameters
}

function Resolve-DemoParameterValue {
	param(
		[hashtable]$Parameters,
		[string]$CurrentValue,
		[string[]]$Names,
		[string]$DefaultValue = ""
	)

	if ($CurrentValue) {
		return $CurrentValue
	}

	foreach ($name in $Names) {
		if (-not $Parameters.ContainsKey($name)) {
			continue
		}

		$value = [string]$Parameters[$name]
		if (-not $value) {
			continue
		}

		if ($value -match '^__SET_[A-Z0-9_]+__$') {
			continue
		}

		return $value
	}

	return $DefaultValue
}