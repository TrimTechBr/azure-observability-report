# AzObservabilityReport

## Version 0.3.3

Topology update: the HTML report now includes an interactive **DCR Association Topology** page to visualize VM/Arc machine relationships with Data Collection Rules and Data Collection Endpoints. This version keeps the v0.3.2 globalization changes.

AzObservabilityReport is a read-only Azure PowerShell solution that inventories observability coverage across Azure and generates a rich, fully offline, navigable HTML report. It covers Diagnostic Settings, destinations, enabled log/metric categories, Log Analytics, Application Insights, Data Collection Rules (DCR), Data Collection Rule Associations (DCRA), Azure Monitor Agent coverage for Azure VMs and Azure Arc machines, and an interactive DCR topology view.

## Main deliverables

- `index.html`: executive overview of global coverage.
- `resources.html`: all resources and Diagnostic Settings status.
- `diagnostics.html`: discovered Diagnostic Settings and configured destinations.
- `categories.html`: supported versus enabled category matrix.
- `dcr.html`: Data Collection Rules and associations.
- `vms.html`: AMA/MMA coverage for Azure VMs and Azure Arc machines.
- `topology.html`: interactive VM/Arc to DCR/DCE topology view with filters and node details.
- `workspaces.html`: Log Analytics workspaces, retention, and table-level retention when enabled.
- `appinsights.html`: Application Insights resources and workspace linkage.
- `errors.html`: collection failures, insufficient permissions, and unsupported resources.
- `data/`: raw JSON and CSV files for audit, troubleshooting, and reprocessing.

## Prerequisites

PowerShell 7+ is recommended.

```powershell
Install-Module Az.Accounts, Az.Monitor, Az.OperationalInsights, Az.ApplicationInsights -Scope CurrentUser -Force
Connect-AzAccount
```

If you want to force the `Search-AzGraph` backend, also install:

```powershell
Install-Module Az.ResourceGraph -Scope CurrentUser -Force
```

Starting with v0.3.0, the default `Auto` mode tries **Azure Resource Graph via REST** first by using `Invoke-AzRestMethod`. This avoids the `Argument types do not match` error that can occur with some combinations of PowerShell and `Az.ResourceGraph`.

Recommended minimum permissions:

- Reader on the evaluated subscriptions or management groups.
- Reader on Log Analytics Workspaces and Application Insights resources.
- Read permissions for `Microsoft.Insights/diagnosticSettings`, `Microsoft.Insights/dataCollectionRules`, and `Microsoft.Insights/dataCollectionRuleAssociations`.

## Quick start

```powershell
.\Invoke-AzObservabilityReport.ps1 -OutputPath C:\Temp\AzObservabilityReport -OpenReport
```

## Recommended execution

```powershell
.\Invoke-AzObservabilityReport.ps1 `
  -OutputPath C:\Temp\AzObservabilityReport `
  -ExcludeSubscriptionNameContains 'MSDN','Sponsorship','Visual Studio' `
  -DiscoveryMode Auto `
  -IncludeWorkspaceTables `
  -OpenReport
```

## Discovery modes

| Mode | Description |
|---|---|
| `Auto` | Default. Tries Resource Graph via REST first, then `Search-AzGraph`, then falls back to ARM/`Get-AzResource`. |
| `ResourceGraphRest` | Forces Azure Resource Graph through REST/`Invoke-AzRestMethod`. Recommended when `Search-AzGraph` has type binding issues. |
| `ResourceGraph` | Forces `Search-AzGraph`. Use only when the `Az.ResourceGraph` module works reliably in your environment. |
| `AzResource` | Uses ARM/`Get-AzResource`. Slower, but useful as a fallback. Since v0.2.2+, it runs without `-ExpandProperties` to avoid provider-specific failures. |

## Useful parameters

| Parameter | Usage |
|---|---|
| `-SubscriptionId` | Limits the inventory to one or more subscriptions. |
| `-TestSubscription` | Temporarily limits execution to a single subscription for testing. Accepts an exact SubscriptionId or a substring of the subscription name. |
| `-ExcludeSubscriptionNameContains` | Excludes subscriptions by name. Example: MSDN, Sponsorship. |
| `-IncludeResourceType` | Evaluates only specific resource types. |
| `-ExcludeResourceType` | Removes resource types from the inventory. |
| `-SkipDiagnosticCategories` | Skips supported category discovery. Speeds up collection but reduces gap-analysis quality. |
| `-SkipDiagnosticSettings` | Skips Diagnostic Settings discovery. Useful to test only base resource discovery. |
| `-IncludeWorkspaceTables` | Collects table-level retention from Log Analytics Workspaces. This can take longer in large environments. |
| `-DeepDcrAssociationScan` | Legacy compatibility flag. Machine-level DCRA scan is now enabled by default unless `-SkipMachineDcrAssociationScan` is used. |
| `-SkipMachineDcrAssociationScan` | Disables per-machine DCRA discovery. Use this to speed up very large executions. |
| `-DiscoveryMode` | Sets the discovery backend: `Auto`, `ResourceGraphRest`, `ResourceGraph`, or `AzResource`. |
| `-AzGraphPageSize` | Page size used by Resource Graph. Maximum: 1000. |
| `-ThrottleDelayMs` | Delay between per-resource calls to reduce throttling risk. |
| `-ShowAzBreakingChangeWarnings` | Shows Azure PowerShell breaking-change warnings that are suppressed by default. |

## Important notes

1. Diagnostic Settings coverage is calculated over resources that appear to support diagnostic categories or already have a Diagnostic Setting configured.
2. Resources that do not expose categories through ARM may appear as `NotSupportedOrUnknown`.
3. The `allLogs` category is treated as full log coverage for the resource.
4. The `audit` category is tracked separately. The solution does not infer every individual category covered by `audit`, because that mapping can vary by resource provider.
5. The report is static and offline. It does not send data outside your environment.
6. In large environments, per-resource collection can take time. For recurring execution, run it from an automation runner with a managed identity and read permissions.
7. Per-machine DCRA validation uses `Get-AzDataCollectionRuleAssociation -ResourceUri <resourceId>` and can increase runtime in environments with many VMs or Arc machines.
8. The topology page is generated offline from `vmAgents`, `dcrAssociations`, and `dcrs` data already collected by the script. It does not call Azure from the browser.

## Quick test against a single subscription

To speed up validation, use `-TestSubscription`. It accepts the **exact SubscriptionId** or a substring of the **subscription name**.

```powershell
.\Invoke-AzObservabilityReport.ps1 `
  -OutputPath "C:\Temp\AzObservabilityReport-Test" `
  -DiscoveryMode ResourceGraphRest `
  -TestSubscription "Networking" `
  -OpenReport
```

After validation, remove `-TestSubscription` to return to the full inventory.

> Note: if the filter matches more than one subscription, the script stops and asks for a more specific filter or the exact SubscriptionId.

## Azure PowerShell breaking-change warnings

By default, the script suppresses `Az.Monitor` breaking-change warnings only in the current PowerShell process by using `Update-AzConfig -DisplayBreakingChangeWarning $false -AppliesTo Az.Monitor -Scope Process`. This does not change the user's global Azure PowerShell configuration. To display the warnings, run the script with `-ShowAzBreakingChangeWarnings`.

## Changelog

### v0.3.3

- Added `topology.html`, an interactive offline topology view for VM/Arc to DCR/DCE associations.
- Added topology filters by subscription, resource group, machine type, association status, and free-text search.
- Added node details panel for machines, DCRs, and DCEs.
- Added topology KPIs and legend for AMA + DCR, AMA without DCR, no AMA, DCR, and DCE states.
- Fixed remaining Portuguese labels in the generated JavaScript UI so the report is fully en-US.

### v0.3.2

- Translated the HTML report, PowerShell output, comments, README, and sample execution file to en-US.
- Updated the generated HTML language tag to `en-US`.
- Kept the v0.3.1 technical behavior unchanged.

### v0.3.1

- Added output directory validation immediately before CSV/JSON/HTML export.
- Recreates or validates `OutputPath`, `data/`, and `assets/` before writing files.
- Ensures export helper functions create their parent directories before writing.

### v0.3.0

- Improved AMA detection for Azure VMs and Azure Arc machines by resolving VM/Arc parent resource IDs from extension resource IDs.
- Enabled machine-level DCRA scanning by default to validate real VM/Arc associations.
- Added dashboard-oriented HTML improvements, including charts and a more visual layout.

### v0.2.7

- Fixed `Argument types do not match` during raw data export.
- Replaced direct export with defensive `Export-ReportCsv` and `Export-ReportJson` helpers.
- Normalized scalars, lists, `Generic.List`, hashtables, and complex objects before CSV/JSON generation.
- Added `DEBUG` logs per exported CSV file.
- If a specific CSV fails, the script records the error in `collection-errors.csv` and continues report generation.
- The HTML `report-data.js` file now also uses safe serialization.

### v0.2.6

- Added scalar-safe count handling for DCR, VM, and Application Insights inventory paths under StrictMode.
- Normalized Resource Graph query outputs with `ConvertTo-ObjectArray` to avoid `.Count` failures when the result has a single object.

### v0.2.4

- Added temporary `-TestSubscription` parameter to accelerate testing with a single subscription.
- `-TestSubscription` accepts either an exact SubscriptionId or a substring of the subscription name.
- Added validation to stop execution when the filter finds no subscription or more than one subscription.
- Updated `config/sample-execution.ps1` with the `$TestSubscription` variable.

### v0.2.3

- Fixed `Get-DestinationSummary` to normalize destination properties returned by `Get-AzDiagnosticSetting`.
- Added handling to avoid `Argument types do not match` when fields such as `WorkspaceId`, `StorageAccountId`, `EventHubAuthorizationRuleId`, `EventHubName`, `MarketplacePartnerId`, `Category`, or `CategoryGroup` are returned as list/object values.
- Added `UnknownOrParseError` fallback to prevent one problematic Diagnostic Setting from stopping the full report.

### v0.2.2

- Changed the default discovery mode to `Auto`.
- Added `ResourceGraphRest`, using `Invoke-AzRestMethod` against the Azure Resource Graph REST endpoint.
- Avoided the `Search-AzGraph` `Argument types do not match` issue by using REST as the first backend.
- Fixed the ARM fallback to avoid `Get-AzResource -ExpandProperties`, preventing failures such as `ResourceNotFound` in orphaned/deleted snapshots and `ApiVersionNotRegistered` in specific providers.
- Fixed `System.Collections.Generic.List` return/cache behavior to arrays to avoid an internal error after ARM collection.

### v0.2.0

- Changed the default backend to `AzResource`/ARM, removing Azure Resource Graph from the critical path.
- Added `-DiscoveryMode` with `AzResource`, `Auto`, and `ResourceGraph` options.
- Added local resource cache to avoid multiple ARM enumerations during the same execution.

### v0.1.3

- Fixed Azure Resource Graph calls by explicitly normalizing SubscriptionIds to `string[]`.
- Removed splatting from the `Search-AzGraph` call to avoid `Argument types do not match` in some versions of the `Az.ResourceGraph` module.

### v0.1.1

- Fixed Azure Resource Graph pagination so it does not send `-Skip 0`.


## v0.3.3-modernized notes

This package keeps the original multi-page structure and PowerShell collection logic, but modernizes the generated HTML output:

- modernized sidebar and visual layout;
- categorized navigation with submenus;
- richer CSS for cards, tables, topology and dashboards;
- multi-select dropdown filters for report tables;
- improved search and filter experience without changing the inventory workflow.

The main execution entry point remains:

```powershell
.\Invoke-AzObservabilityReport.ps1
```
