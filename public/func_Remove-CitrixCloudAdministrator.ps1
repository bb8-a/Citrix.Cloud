function Remove-CitrixCloudAdministrator
{
<#
    .SYNOPSIS
        Removes a Citrix Cloud administrator.

    .DESCRIPTION
        The Remove-CitrixCloudAdministrator cmdlet sends a DELETE request to the Citrix Cloud Administrators API (DeleteAdministrator) and removes
        an administrator from the customer. The administrator loses all access to the Citrix Cloud account.

        To cancel an invitation that has not been accepted yet, use Remove-CitrixCloudAdministratorInvitation.

        The cmdlet asks for confirmation by default. Use -WhatIf to preview it and -Confirm:$false to skip the prompt in scripts.

        Authentication uses the session created by Connect-CitrixCloud (from the Citrix.Cloud.Authentication module). Run Connect-CitrixCloud first.

        Compatible with Windows PowerShell 5.1 and PowerShell 7+ (Windows, macOS, Linux).

    .PARAMETER Id
        The Citrix Cloud administrator ID, up to 100 characters.

    .PARAMETER DisplayName
        Shown in the confirmation prompt. Not sent to the API. It is filled in when you pipe from Get-CitrixCloudAdministrator.

    .PARAMETER PassThru
        Returns an object that confirms the administrator was removed.

    .EXAMPLE
        PS C:\> Remove-CitrixCloudAdministrator -Id $id -WhatIf

        Shows what would be removed, without sending the request.

    .EXAMPLE
        PS C:\> Get-CitrixCloudAdministrator -All | Where-Object { $_.email -eq 'jenny.rosen@example.com' } | Remove-CitrixCloudAdministrator

        Finds an administrator by email and removes it after confirmation.

    .INPUTS
        System.String (Id, by property name; also accepts userId; DisplayName by property name)

    .OUTPUTS
        None, or System.Management.Automation.PSCustomObject with -PassThru

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        Get-CitrixCloudAdministrator

    .LINK
        Remove-CitrixCloudAdministratorInvitation

    .LINK
        New-CitrixCloudAdministrator

    .LINK
        Connect-CitrixCloud

    .LINK
        https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-administrators/overview.html
#>
    [CmdletBinding(PositionalBinding = $false, SupportsShouldProcess, ConfirmImpact = 'High', HelpUri = 'https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-administrators/overview.html')]
    [OutputType([void], [pscustomobject])]
    param
    (
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [Alias('UserId')]
        [ValidateNotNullOrEmpty()]
        [ValidateLength(1, 100)]
        [string]$Id,
        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$DisplayName,
        [switch]$PassThru
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = "DeleteAdministrator"
        $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start $cmdName (ParameterSet: $($PSCmdlet.ParameterSetName)).")
        try
        {
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Begin block completed in $($sw.ElapsedMilliseconds) ms.")
        }
        catch
        {
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Error,Begin block failed: $($_.Exception.Message)")
            $PSCmdlet.ThrowTerminatingError($_)
        }
        finally
        {
            $sw.Stop()
        }
    }
    process
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        try
        {
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start process block (Id: $Id).")
            $headers = Get-CitrixAuthHeader
            $session = Get-CitrixCloudSession
            $uri = '{0}/administrators/{1}' -f $session.BaseUri.TrimEnd('/'), [System.Uri]::EscapeDataString($Id)
            $label = $DisplayName
            if (-not $label) { $label = $Id }
            if (-not $PSCmdlet.ShouldProcess("Administrator '$label' in Citrix Cloud customer '$($session.CustomerId)'", 'Remove administrator'))
            {
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Skipped by ShouldProcess (-WhatIf or declined -Confirm).")
                return
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Request DELETE $uri (CustomerId: $($session.CustomerId)).")
            $null = Invoke-RestMethod -Uri $uri -Method Delete -Headers $headers -ErrorAction Stop
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Administrator '$label' removed.")
            if ($PassThru)
            {
                $PSCmdlet.WriteObject([pscustomobject]@{
                    Id          = $Id
                    DisplayName = $DisplayName
                    Removed     = $true
                })
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Process block completed in $($sw.ElapsedMilliseconds) ms.")
        }
        catch
        {
            $err = $_
            $statusCode = $null
            $retryAfter = $null
            $resp = $err.Exception.Response
            if ($resp)
            {
                $statusCode = [int]$resp.StatusCode
                if ($statusCode -eq 429)
                {
                    if ($resp.Headers -is [System.Net.WebHeaderCollection])
                    {
                        $retryAfter = $resp.Headers['Retry-After']
                    }
                    elseif ($resp.Headers.RetryAfter -and $resp.Headers.RetryAfter.Delta)
                    {
                        $retryAfter = $resp.Headers.RetryAfter.Delta.TotalSeconds
                    }
                }
            }
            $detail = $err.Exception.Message
            if ($statusCode) { $detail = 'HTTP {0}: {1}' -f $statusCode, $detail }
            if ($retryAfter) { $detail = '{0} (rate limited, retry after {1} s)' -f $detail, $retryAfter }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Error,Process block failed: $detail")
            $PSCmdlet.ThrowTerminatingError($err)
        }
        finally
        {
            $sw.Stop()
        }
    }
    end
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        try
        {
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start end block.")
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,End block completed in $($sw.ElapsedMilliseconds) ms. Finished $cmdName.")
        }
        catch
        {
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Error,End block failed: $($_.Exception.Message)")
            $PSCmdlet.ThrowTerminatingError($_)
        }
        finally
        {
            $sw.Stop()
        }
    }
}
