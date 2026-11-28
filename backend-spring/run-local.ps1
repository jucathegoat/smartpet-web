$ErrorActionPreference = 'Stop'

$envPath = Join-Path (Split-Path -Parent $PSScriptRoot) '.env'
if (-not (Test-Path -LiteralPath $envPath)) {
    throw "Arquivo .env não encontrado em: $envPath"
}

$config = @{}
Get-Content -LiteralPath $envPath | ForEach-Object {
    if ($_ -match '^\s*([^#=]+)\s*=\s*(.*?)\s*$') {
        $key = $matches[1].Trim()
        $value = $matches[2].Trim()
        if ($value.Length -ge 2 -and (($value.StartsWith('"') -and $value.EndsWith('"')) -or ($value.StartsWith("'") -and $value.EndsWith("'")))) {
            $value = $value.Substring(1, $value.Length - 2)
        }
        $config[$key] = $value
    }
}

$requiredKeys = @('db_host', 'db_port', 'db_schema', 'db_user', 'db_pass')
$missingKeys = @($requiredKeys | Where-Object { [string]::IsNullOrWhiteSpace($config[$_]) })
if ($missingKeys.Count -gt 0) {
    throw "Chaves ausentes no .env: $($missingKeys -join ', ')"
}

$sslMode = if ([string]::IsNullOrWhiteSpace($config['db_ssl'])) { 'REQUIRED' } else { $config['db_ssl'] }
$env:SMARTPET_DB_URL = "jdbc:mysql://$($config['db_host']):$($config['db_port'])/$($config['db_schema'])?sslMode=$sslMode"
$env:SMARTPET_DB_USER = $config['db_user']
$env:SMARTPET_DB_PASSWORD = $config['db_pass']
if ($config.ContainsKey('admin_user')) { $env:ADMIN_USER = $config['admin_user'] }
if ($config.ContainsKey('admin_password')) { $env:ADMIN_PASSWORD = $config['admin_password'] }

Set-Location $PSScriptRoot
Write-Host 'Iniciando SmartPet com o banco configurado no .env...'
& .\mvnw.cmd spring-boot:run
exit $LASTEXITCODE
