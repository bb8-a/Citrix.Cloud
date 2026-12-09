@{
    # Script module file associated with this manifest
    RootModule = 'Citrix.Cloud.psm1'

    # Version number of this module
    ModuleVersion = '1.0.0.0'

    # Supported PSEditions (Windows PowerShell 5.1 = Desktop, PowerShell 7 = Core)
    CompatiblePSEditions = @('Desktop', 'Core')

    # ID used to uniquely identify this module
    GUID = '5b2e7c90-3d14-4f6a-8e21-c0a9d7f43b68'

    # Author of this module
    Author = 'Oort Cloud Systems'

    # Company or vendor of this module
    CompanyName = 'Oort Cloud Systems'

    # Copyright statement for this module
    Copyright = '(c) 2024-2026 Oort Cloud Systems. All rights reserved. Licensed under the MIT License.'

    # Description of the functionality provided by this module
    Description = 'Cmdlets for the Citrix Cloud REST APIs: administrators, Connectors, resource locations, notifications, service states, system log, webhook subscriptions, licensing and the public connectivity allowlist. Signs in through the Citrix.Cloud.Authentication session. Not affiliated with or endorsed by Cloud Software Group or Citrix.'

    # Minimum version of the PowerShell engine required by this module
    PowerShellVersion = '5.1'

    # Modules that must be imported into the global environment prior to importing this module
    RequiredModules = @(
        @{ ModuleName = 'Citrix.Cloud.Authentication'; ModuleVersion = '1.0.0.1' }
    )

    # Functions to export from this module. Keep this list in step with the files in the public folder.
    FunctionsToExport = @(
        'Get-CitrixCloudActiveUse'
        'Get-CitrixCloudActiveUseHistory'
        'Get-CitrixCloudAdministrator'
        'Get-CitrixCloudAdministratorAccess'
        'Get-CitrixCloudBandwidthDetail'
        'Get-CitrixCloudBandwidthOverage'
        'Get-CitrixCloudBandwidthSummary'
        'Get-CitrixCloudBandwidthTrend'
        'Get-CitrixCloudBandwidthUsage'
        'Get-CitrixCloudBandwidthUsageHistory'
        'Get-CitrixCloudConcurrentLicenseHistory'
        'Get-CitrixCloudConcurrentLicenseSummary'
        'Get-CitrixCloudConnector'
        'Get-CitrixCloudConnectorMetricData'
        'Get-CitrixCloudCspLicenseHistory'
        'Get-CitrixCloudCspLicenseSummary'
        'Get-CitrixCloudCspOnPremLicenseHistory'
        'Get-CitrixCloudCspOnPremLicenseSummary'
        'Get-CitrixCloudCspOnPremLicenseUsage'
        'Get-CitrixCloudLicenseDevice'
        'Get-CitrixCloudLicenseHistory'
        'Get-CitrixCloudLicenseUsage'
        'Get-CitrixCloudLicenseUser'
        'Get-CitrixCloudNotification'
        'Get-CitrixCloudResourceLocation'
        'Get-CitrixCloudServiceState'
        'Get-CitrixCloudSystemLog'
        'Get-CitrixConnectivityAllowlist'
        'New-CitrixCloudAdministrator'
        'New-CitrixCloudNotification'
        'New-CitrixCloudResourceLocation'
        'New-CitrixCloudWebhookSubscription'
        'Remove-CitrixCloudAdministrator'
        'Remove-CitrixCloudAdministratorInvitation'
        'Remove-CitrixCloudConnector'
        'Remove-CitrixCloudResourceLocation'
        'Revoke-CitrixCloudLicense'
        'Set-CitrixCloudAdministratorAccess'
        'Set-CitrixCloudCspOnPremUserTag'
        'Set-CitrixCloudResourceLocation'
    )

    # Cmdlets, variables and aliases are not exported. Use explicit empty arrays rather than wildcards.
    CmdletsToExport = @()
    VariablesToExport = @()
    AliasesToExport = @()

    # Private data to pass to the module specified in RootModule
    PrivateData = @{
        PSData = @{
            # Tags applied to this module. These help with module discovery in online galleries.
            Tags = @('Citrix', 'CitrixCloud', 'REST', 'API', 'Administrators', 'Connector', 'ResourceLocation', 'Notifications', 'SystemLog', 'Webhooks', 'Allowlist', 'Windows', 'Linux', 'macOS', 'PSEdition_Desktop', 'PSEdition_Core')

            # A URL to the license for this module
            LicenseUri = 'https://github.com/bb8-a/Citrix.Cloud/blob/main/LICENSE'

            # A URL to the main website for this project
            ProjectUri = 'https://github.com/bb8-a/Citrix.Cloud'

            # Release notes for this module
            ReleaseNotes = 'Initial release. 40 cmdlets for administrators, Connectors, resource locations, notifications, service states, the system log, webhook subscriptions, licensing and the connectivity allowlist.'
        }
    }

    # HelpInfo URI of this module
    # HelpInfoURI = ''
}
