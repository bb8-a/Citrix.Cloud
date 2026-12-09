# Citrix.Cloud

A cross-platform PowerShell module with cmdlets for the Citrix Cloud REST APIs. It covers administrators, Connectors, resource locations, notifications, service states, the system log, webhook subscriptions, licensing and the public connectivity allowlist.

It signs in through the session from [Citrix.Cloud.Authentication](https://github.com/bb8-a/Citrix.Cloud.Authentication), so you connect once with `Connect-CitrixCloud` and every cmdlet reuses that session. The module stores no credentials or tokens of its own.

> Not affiliated with or endorsed by Cloud Software Group or Citrix.

## Features

- 40 cmdlets built from the published Citrix Cloud API specifications, in one consistent format
- One sign-in for all of them, using a service principal (see `Citrix.Cloud.Authentication`)
- `New-`, `Set-` and `Remove-` cmdlets support `-WhatIf` and `-Confirm`; removals and access changes ask for confirmation by default
- Detailed verbose logging with a timestamp, the API operation ID, a level and a message
- Clear errors that include the HTTP status code, and the `Retry-After` time when Citrix Cloud rate limits you
- Runs on Windows PowerShell 5.1 and on PowerShell 7 (Windows, macOS and Linux)

## Requirements

- Windows PowerShell 5.1, or PowerShell 7.0 or later
- The `Citrix.Cloud.Authentication` module, version 1.0.0 or later
- A Citrix Cloud service principal (Client ID and secret) with access to the services you call. Create it in Citrix Cloud under **Identity and Access Management > API Access**
- Outbound HTTPS access to `api.cloud.com` (or `api.citrixcloud.jp` for the Japan region), and to `core.citrixworkspacesapi.net` and `webhooks.citrixworkspacesapi.net` for the cmdlets that use those hosts

## Installation

Clone both repositories and import the modules:

```powershell
git clone https://github.com/bb8-a/Citrix.Cloud.Authentication.git
git clone https://github.com/bb8-a/Citrix.Cloud.git
Import-Module .\Citrix.Cloud.Authentication\Citrix.Cloud.Authentication.psd1
Import-Module .\Citrix.Cloud\Citrix.Cloud.psd1
```

To make them available in every session, copy both folders into one of the paths listed in `$env:PSModulePath`. If the modules are on the PowerShell Gallery, `Install-Module Citrix.Cloud -Scope CurrentUser` also installs `Citrix.Cloud.Authentication`.

### Execution policy and downloaded files

If you downloaded a zip file, Windows marks every file as coming from the internet. With the `RemoteSigned` or `AllSigned` execution policy, importing it then fails with `The file ... is not digitally signed`. Unblock the files first:

```powershell
Get-ChildItem .\Citrix.Cloud -Recurse -File | Unblock-File
Import-Module .\Citrix.Cloud\Citrix.Cloud.psd1 -Force
```

Cloning with `git clone` does not add the internet mark. If `Get-ExecutionPolicy -List` shows a `MachinePolicy` or `UserPolicy` value, Group Policy enforces it and `Set-ExecutionPolicy` cannot override it.

## Quick start

```powershell
Import-Module Citrix.Cloud

# UserName = Client ID, Password = Client Secret
Connect-CitrixCloud -CustomerId 'abc123' -Credential (Get-Credential -Message 'Client ID and Secret')

# Connectors and the resource locations they belong to
Get-CitrixCloudResourceLocation
Get-CitrixCloudConnector | Format-Table -AutoSize

# What changed in the last day
Get-CitrixCloudSystemLog -StartDateTime (Get-Date).AddDays(-1) -All |
    Select-Object utcTimestamp, eventType, actorDisplayName, targetDisplayName, MessageText

# Preview a change before you make it
Remove-CitrixCloudResourceLocation -Id '00000000-0000-0000-0000-000000000000' -WhatIf

# Licensing: current usage, the last six months, and who holds licenses
Get-CitrixCloudLicenseUsage
Get-CitrixCloudLicenseHistory -StartDate (Get-Date).AddMonths(-6) -EndDate (Get-Date)
Get-CitrixCloudLicenseUser -Take 100

Disconnect-CitrixCloud
```

`Get-CitrixConnectivityAllowlist` is public and does not need `Connect-CitrixCloud`.

## Cmdlets

### Administrators

| Cmdlet | Description |
| --- | --- |
| `Get-CitrixCloudAdministrator` | Lists administrators, or returns one by ID. |
| `Get-CitrixCloudAdministratorAccess` | Returns an administrator's access type and policies. |
| `New-CitrixCloudAdministrator` | Creates an administrator or sends an invitation. |
| `Set-CitrixCloudAdministratorAccess` | Changes an administrator's access type and policies. |
| `Remove-CitrixCloudAdministrator` | Removes an administrator. |
| `Remove-CitrixCloudAdministratorInvitation` | Cancels a pending invitation. |

### Connectors and resource locations

| Cmdlet | Description |
| --- | --- |
| `Get-CitrixCloudConnector` | Lists Cloud Connectors (edge servers). |
| `Get-CitrixCloudConnectorMetricData` | Returns CPU, memory, network and disk metrics for a Connector. |
| `Remove-CitrixCloudConnector` | Deletes a Connector. |
| `Get-CitrixCloudResourceLocation` | Lists resource locations. |
| `New-CitrixCloudResourceLocation` | Creates a resource location. |
| `Set-CitrixCloudResourceLocation` | Updates a resource location. |
| `Remove-CitrixCloudResourceLocation` | Deletes a resource location. |

### Notifications, status, logs and events

| Cmdlet | Description |
| --- | --- |
| `Get-CitrixCloudNotification` | Retrieves notifications. |
| `New-CitrixCloudNotification` | Creates a notification shown to administrators in the console. |
| `Get-CitrixCloudServiceState` | Returns the service entitlement states of the customer. |
| `Get-CitrixCloudSystemLog` | Returns system log records, with a time range and client-side filters. |
| `New-CitrixCloudWebhookSubscription` | Creates a webhook subscription (URL or Azure Service Bus). |
| `Get-CitrixConnectivityAllowlist` | Returns the FQDNs, IP ranges and ports to allow through your firewall. No sign-in needed. |

### Licensing

Most cmdlets read your own customer. Add `-Customer <tenant CCID>` to read one of your tenants from the partner view. Add `-CspTenant` when you are a tenant of a Citrix Service Provider. Dates are `[datetime]` values; the cmdlets send only the format the API expects (year and month, or full date).

| Cmdlet | Description |
| --- | --- |
| `Get-CitrixCloudLicenseUsage` | Current Citrix DaaS user/device license usage. |
| `Get-CitrixCloudLicenseHistory` | Monthly user/device license usage history. |
| `Get-CitrixCloudLicenseUser` | Users that consume licenses (`-Concurrent` for the concurrent model, `-CspTenant` for a CSP tenant). |
| `Get-CitrixCloudLicenseDevice` | Devices that consume licenses (`-Concurrent` for the concurrent model). |
| `Get-CitrixCloudConcurrentLicenseSummary` | Current and peak concurrent device counts. |
| `Get-CitrixCloudConcurrentLicenseHistory` | Concurrent device history, monthly or daily peaks. |
| `Get-CitrixCloudActiveUse` | Current Citrix DaaS active use. |
| `Get-CitrixCloudActiveUseHistory` | Daily or (`-Monthly`) monthly active use history. |
| `Get-CitrixCloudBandwidthSummary` | Gateway Service bandwidth usage summary. |
| `Get-CitrixCloudBandwidthDetail` | Gateway Service bandwidth usage details. |
| `Get-CitrixCloudBandwidthOverage` | Gateway Service bandwidth overage by month. |
| `Get-CitrixCloudBandwidthTrend` | Gateway Service usage per month, or `-Cumulative`. |
| `Get-CitrixCloudBandwidthUsage` | Current Gateway Service bandwidth usage (deprecated API). |
| `Get-CitrixCloudBandwidthUsageHistory` | Monthly Gateway Service bandwidth history (deprecated API). |
| `Get-CitrixCloudCspLicenseSummary` | Citrix Service Provider Citrix DaaS usage summary for a month. |
| `Get-CitrixCloudCspLicenseHistory` | Citrix Service Provider Citrix DaaS usage history. |
| `Get-CitrixCloudCspOnPremLicenseUsage` | CSP license usage of non-LAS on-premises deployments. |
| `Get-CitrixCloudCspOnPremLicenseHistory` | History of the above. |
| `Get-CitrixCloudCspOnPremLicenseSummary` | CSP usage summary of LAS-integrated on-premises deployments. |
| `Set-CitrixCloudCspOnPremUserTag` | Links on-premises users to a managed customer (supports `-WhatIf`). |
| `Revoke-CitrixCloudLicense` | Releases the licenses held by users or devices (asks for confirmation; supports `-WhatIf`). |

Use `Get-Help <cmdlet> -Full` for the parameters and examples of each cmdlet.

## Using it with other modules

| Module | Purpose |
| --- | --- |
| [Citrix.Cloud.Authentication](https://github.com/bb8-a/Citrix.Cloud.Authentication) | Required. Signs in and shares the session. |
| `Citrix.Cloud.Status` | Reads the public status page (status.cloud.com). No sign-in. |
| `Citrix.Cloud.ConnectorAppliance` | Reads a Connector Appliance. It has its own login and does not use the Citrix Cloud session. |

## Repository layout

```
Citrix.Cloud/
  Citrix.Cloud.psd1     Module manifest
  Citrix.Cloud.psm1     Loads the files below and exports the public cmdlets
  LICENSE
  README.md
  private/              Private helpers (priv_*.ps1); none yet
  public/               One file per cmdlet (func_<Verb-Noun>.ps1)
```

The module loads every `priv_*.ps1` file, then every `func_*.ps1` file, and exports a function for each public file. Keep `FunctionsToExport` in the manifest in step with the files in `public/`.

## Verbose logging

Add `-Verbose` to any cmdlet to see what it is doing. Each line has this form:

```
timestamp,OperationId,Level,Message
```

`Level` is `Information`, `Success` or `Error`. Secrets, tokens and request bodies that hold secrets are never logged.

## Security notes

- The module holds no credentials or token. It reads the session from `Citrix.Cloud.Authentication`, which keeps the token as a `SecureString`. On macOS and Linux .NET does not encrypt `SecureString` in memory.
- Every module in the PowerShell process can read the shared session, so module separation is not a security boundary. Run `Disconnect-CitrixCloud` when you are finished.
- Store the service principal secret in a secret manager such as `Microsoft.PowerShell.SecretManagement`, not in a script.
- Use `-WhatIf` before you create, change or remove anything. Removing an administrator, Connector or resource location, or releasing licenses, cannot be undone from this module.
- Webhook URLs, authorization headers and Service Bus connection strings are secrets. `New-CitrixCloudWebhookSubscription` takes them as `SecureString` and does not log them, but the API can return them in its response, so do not log or store that output.

## License

MIT. See [LICENSE](LICENSE).
