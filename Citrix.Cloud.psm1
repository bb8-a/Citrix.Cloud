<#
    Module Name: Citrix.Cloud
    Description: Cross-platform (Windows PowerShell 5.1, and PowerShell 7 on Windows, macOS and Linux) module with cmdlets for the Citrix Cloud REST APIs: administrators, Connectors, resource locations, notifications, service states, the system log, webhook subscriptions, licensing and the public connectivity allowlist. Every cmdlet except Get-CitrixConnectivityAllowlist signs in through the session that Connect-CitrixCloud creates in the Citrix.Cloud.Authentication module, which this module lists under RequiredModules. The session is read through Get-CitrixAuthHeader and Get-CitrixCloudSession and is never copied into this module.
    Security and privacy notes:
        -Session reuse, secrets and write operations
        -This module holds no credentials and no token. The bearer token stays in the Citrix.Cloud.Authentication session as a SecureString and is converted to plain text only while a request header is built. Passwords, tokens and webhook secrets are never written to the verbose log. Cmdlets that change Citrix Cloud (New-, Set- and Remove-) support -WhatIf and -Confirm, and the Remove- and Set- cmdlets ask for confirmation by default. Test them with -WhatIf first. The session is shared by every module in the PowerShell process, so module separation is not a security boundary.
#>

# Windows PowerShell 5.1 does not negotiate TLS 1.2 by default on older .NET configurations
if ($PSVersionTable.PSVersion.Major -lt 6)
{
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
}

# Join-Path and $PSScriptRoot keep this working on Linux/macOS, where paths are case-sensitive and use '/'
$privateFiles = @(Get-ChildItem -Path (Join-Path $PSScriptRoot 'private') -Filter 'priv_*.ps1' -File -Recurse -ErrorAction SilentlyContinue)
$publicFiles  = @(Get-ChildItem -Path (Join-Path $PSScriptRoot 'public')  -Filter 'func_*.ps1' -File -Recurse -ErrorAction SilentlyContinue)

# Private helpers first, then public cmdlets
foreach ($file in ($privateFiles + $publicFiles))
{
    try
    {
        . $file.FullName
    }
    catch
    {
        throw "Failed to load '$($file.FullName)': $($_.Exception.Message)"
    }
}
if ($publicFiles.Count -gt 0)
{
    Export-ModuleMember -Function ($publicFiles.BaseName | ForEach-Object { ($_ -split '_', 2)[1] })
}
