# Execução recomendada - v0.2.4
# O modo Auto tenta Resource Graph via REST primeiro e cai para outros backends se necessário.

$scriptPath = Join-Path $PSScriptRoot "..\Invoke-AzObservabilityReport.ps1"

# Opcional: preencha para testar somente uma subscription.
# Aceita SubscriptionId exato ou trecho do nome da subscription.
# Exemplos:
# $TestSubscription = "Networking"
# $TestSubscription = "00000000-0000-0000-0000-000000000000"
$TestSubscription = ""

$params = @{
    OutputPath                      = "C:\Temp\AzObservabilityReport"
    ExcludeSubscriptionNameContains = @("MSDN", "Sponsorship", "Visual Studio")
    DiscoveryMode                   = "Auto"
    IncludeWorkspaceTables          = $true
    DeepDcrAssociationScan          = $true
    OpenReport                      = $true
}

if (-not [string]::IsNullOrWhiteSpace($TestSubscription)) {
    $params.TestSubscription = $TestSubscription
    $params.OutputPath = "C:\Temp\AzObservabilityReport-Test"
}

& $scriptPath @params

# Para forçar somente Resource Graph via REST:
# $params.DiscoveryMode = "ResourceGraphRest"
# & $scriptPath @params
