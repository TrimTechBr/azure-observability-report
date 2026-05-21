# Recommended execution - v0.3.3
# Auto mode tries Resource Graph through REST first and falls back to other backends when needed.

$scriptPath = Join-Path $PSScriptRoot "..\Invoke-AzObservabilityReport.ps1"

# Optional: set this value to test only one subscription.
# Accepts either an exact SubscriptionId or a substring of the subscription name.
# Examples:
# $TestSubscription = "Networking"
# $TestSubscription = "00000000-0000-0000-0000-000000000000"
$TestSubscription = ""

$params = @{
    OutputPath                      = "C:\Temp\AzObservabilityReport"
    ExcludeSubscriptionNameContains = @("MSDN", "Sponsorship", "Visual Studio")
    DiscoveryMode                   = "Auto"
    IncludeWorkspaceTables          = $true
    # Machine-level DCRA collection is enabled by default.
    # To speed up very large executions, use SkipMachineDcrAssociationScan = $true.
    OpenReport                      = $true
}

if (-not [string]::IsNullOrWhiteSpace($TestSubscription)) {
    $params.TestSubscription = $TestSubscription
    $params.OutputPath = "C:\Temp\AzObservabilityReport-Test"
}

& $scriptPath @params

# To force Resource Graph through REST only:
# $params.DiscoveryMode = "ResourceGraphRest"
# & $scriptPath @params
