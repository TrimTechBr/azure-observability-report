# AzObservabilityReport

Solução Azure PowerShell para inventariar observabilidade no Azure e gerar um relatório HTML navegável com cobertura de Diagnostic Settings, destinos, categorias de logs/métricas, Log Analytics, Application Insights, DCR/DCRA e cobertura de Azure Monitor Agent em VMs/Arc.

## Principais entregas

- `index.html`: visão executiva de cobertura global.
- `resources.html`: todos os recursos e status de diagnostic settings.
- `diagnostics.html`: diagnostic settings encontrados e destinos configurados.
- `categories.html`: matriz de categorias suportadas x habilitadas.
- `dcr.html`: Data Collection Rules e associações.
- `vms.html`: cobertura de AMA/MMA em VMs Azure e Azure Arc.
- `workspaces.html`: Log Analytics workspaces, retenção e tabelas, se habilitado.
- `appinsights.html`: Application Insights e vínculo com workspace.
- `errors.html`: falhas de coleta, permissões insuficientes e recursos não suportados.
- `data/`: JSON e CSVs brutos para auditoria e reprocessamento.

## Pré-requisitos

PowerShell 7+ recomendado.

```powershell
Install-Module Az.Accounts, Az.Monitor, Az.OperationalInsights, Az.ApplicationInsights -Scope CurrentUser -Force
Connect-AzAccount
```

Se você quiser forçar o backend `Search-AzGraph`, instale também:

```powershell
Install-Module Az.ResourceGraph -Scope CurrentUser -Force
```

A partir da v0.2.7, o modo padrão `Auto` tenta primeiro **Azure Resource Graph via REST**, usando `Invoke-AzRestMethod`. Isso evita o erro `Argument types do not match` que pode ocorrer em algumas combinações de PowerShell + Az.ResourceGraph.

Permissões mínimas recomendadas:

- Reader nas subscriptions/management groups avaliados.
- Reader nos Log Analytics Workspaces e Application Insights.
- Permissões de leitura em `Microsoft.Insights/diagnosticSettings`, `Microsoft.Insights/dataCollectionRules` e `Microsoft.Insights/dataCollectionRuleAssociations`.

## Execução rápida

```powershell
.\Invoke-AzObservabilityReport.ps1 -OutputPath C:\Temp\AzObservabilityReport -OpenReport
```

## Execução recomendada

```powershell
.\Invoke-AzObservabilityReport.ps1 `
  -OutputPath C:\Temp\AzObservabilityReport `
  -ExcludeSubscriptionNameContains 'MSDN','Sponsorship','Visual Studio' `
  -DiscoveryMode Auto `
  -IncludeWorkspaceTables `
  -DeepDcrAssociationScan `
  -OpenReport
```

## Modos de descoberta

| Modo | Descrição |
|---|---|
| `Auto` | Padrão. Tenta Resource Graph via REST; se falhar, tenta `Search-AzGraph`; se falhar, cai para ARM/`Get-AzResource`. |
| `ResourceGraphRest` | Força Azure Resource Graph via REST/`Invoke-AzRestMethod`. Recomendado para seu cenário. |
| `ResourceGraph` | Força `Search-AzGraph`. Útil apenas se o módulo `Az.ResourceGraph` estiver funcionando sem erro. |
| `AzResource` | Usa ARM/`Get-AzResource`. Mais lento, mas serve como fallback. Na v0.2.2+ roda sem `-ExpandProperties` para evitar falhas de provider. |

## Parâmetros úteis

| Parâmetro | Uso |
|---|---|
| `-SubscriptionId` | Limita o inventário a uma ou mais subscriptions. |
| `-TestSubscription` | Limita temporariamente a execução a uma única subscription para testes. Aceita SubscriptionId exato ou trecho do nome. |
| `-ExcludeSubscriptionNameContains` | Ignora subscriptions pelo nome. Ex.: MSDN, Sponsorship. |
| `-IncludeResourceType` | Avalia somente tipos específicos de recursos. |
| `-ExcludeResourceType` | Remove tipos de recursos do inventário. |
| `-SkipDiagnosticCategories` | Não consulta categorias suportadas; acelera a coleta, mas reduz a qualidade da análise de gap. |
| `-SkipDiagnosticSettings` | Não consulta diagnostic settings; útil para testar somente descoberta base. |
| `-IncludeWorkspaceTables` | Coleta retenção por tabela nos Log Analytics Workspaces. Pode demorar em ambientes grandes. |
| `-DeepDcrAssociationScan` | Consulta DCRA por recurso usando `Get-AzDataCollectionRuleAssociation`. Mais completo, porém mais lento. |
| `-DiscoveryMode` | Define o backend de descoberta: `Auto`, `ResourceGraphRest`, `ResourceGraph` ou `AzResource`. |
| `-AzGraphPageSize` | Tamanho de página usado no Resource Graph. Máximo: 1000. |
| `-ThrottleDelayMs` | Pausa entre chamadas por recurso para reduzir risco de throttling. |

## Observações importantes

1. A cobertura de Diagnostic Settings é calculada sobre recursos que aparentam suportar categorias de diagnóstico ou que possuem diagnostic setting configurado.
2. Recursos que não expõem categorias pelo ARM podem aparecer como `NotSupportedOrUnknown`.
3. Categoria `allLogs` é tratada como cobertura completa de logs do recurso.
4. Categoria `audit` é registrada separadamente; a solução não tenta inferir todas as categorias individuais cobertas por `audit`, pois essa associação pode variar por provider.
5. O relatório é estático e offline. Ele não envia dados para fora do ambiente.
6. Em ambientes grandes, a coleta por recurso pode demorar. Para execução recorrente, rode via runner/automation com identidade gerenciada e permissões de leitura.

## Changelog

### v0.2.7

- Corrige falha `Argument types do not match` na etapa `Exportando dados brutos`.
- Substitui exportação direta por exportação defensiva com `Export-ReportCsv` e `Export-ReportJson`.
- Normaliza objetos escalares, listas, `Generic.List`, hashtables e objetos complexos antes de gerar CSV/JSON.
- Adiciona logs `DEBUG` por arquivo CSV exportado para facilitar diagnóstico.
- Se um CSV específico falhar, o script registra erro em `collection-errors.csv` e continua a geração do relatório.
- O `report-data.js` do HTML agora também usa serialização segura.

### v0.2.6

- Adicionado parâmetro temporário `-TestSubscription` para acelerar testes com uma única subscription.
- `-TestSubscription` aceita SubscriptionId exato ou trecho do nome da subscription.
- Adicionada validação para interromper a execução quando o filtro não encontra nenhuma subscription ou encontra múltiplas subscriptions.
- Atualizado `config/sample-execution.ps1` com variável `$TestSubscription`.

### v0.2.3

- Corrigida a função `Get-DestinationSummary` para normalizar propriedades de destino retornadas pelo `Get-AzDiagnosticSetting`.
- Adicionado tratamento para evitar `Argument types do not match` quando campos como `WorkspaceId`, `StorageAccountId`, `EventHubAuthorizationRuleId`, `EventHubName`, `MarketplacePartnerId`, `Category` ou `CategoryGroup` vêm como lista/objeto.
- Adicionado fallback `UnknownOrParseError` para impedir que um diagnostic setting problemático interrompa o relatório inteiro.

### v0.2.2
- Altera o modo padrão para `Auto`.
- Adiciona backend `ResourceGraphRest`, usando `Invoke-AzRestMethod` contra o endpoint REST do Azure Resource Graph.
- Evita o erro `Argument types do not match` do `Search-AzGraph` usando REST como primeiro backend.
- Corrige fallback ARM para não usar `Get-AzResource -ExpandProperties`, evitando falhas como `ResourceNotFound` em snapshots órfãos/deletados e `ApiVersionNotRegistered` em providers específicos.
- Corrige retorno/cache de `System.Collections.Generic.List` para array, evitando erro interno depois da coleta ARM.

### v0.2.0
- Altera o backend padrão para `AzResource`/ARM, removendo o Azure Resource Graph do caminho crítico.
- Adiciona `-DiscoveryMode` com opções `AzResource`, `Auto` e `ResourceGraph`.
- Mantém cache local de recursos para evitar múltiplas enumerações ARM na mesma execução.

### v0.1.3
- Corrige chamada do Azure Resource Graph com normalização explícita de SubscriptionIds para string[].
- Remove splatting na chamada de Search-AzGraph para evitar erro `Argument types do not match` em algumas versões do módulo Az.ResourceGraph.

### v0.1.1
- Corrige paginação do Azure Resource Graph para não enviar `-Skip 0`.


## Avisos de breaking change do Azure PowerShell

Por padrão, o script suprime apenas no escopo do processo PowerShell os avisos de breaking change do módulo `Az.Monitor`, usando `Update-AzConfig -DisplayBreakingChangeWarning $false -AppliesTo Az.Monitor -Scope Process`. Isso não altera a configuração global do usuário. Para exibir os avisos, execute com `-ShowAzBreakingChangeWarnings`.

## Execução rápida para testes em uma única subscription

Para acelerar validações, use `-TestSubscription`. Ele aceita o **SubscriptionId exato** ou um trecho do **nome da subscription**.

```powershell
.\Invoke-AzObservabilityReport.ps1 `
  -OutputPath "C:\Temp\AzObservabilityReport-Test" `
  -DiscoveryMode ResourceGraphRest `
  -TestSubscription "Networking" `
  -OpenReport
```

Quando a validação terminar, remova o parâmetro `-TestSubscription` para voltar ao inventário completo.

> Observação: se o filtro encontrar mais de uma subscription, o script interrompe a execução e pede um filtro mais específico ou o SubscriptionId exato.


## v0.2.6

- Added scalar-safe count handling for DCR/VM/Application Insights inventory paths under StrictMode.
- Normalized Resource Graph query outputs with `ConvertTo-ObjectArray` to avoid `.Count` failures when the result has a single object.
