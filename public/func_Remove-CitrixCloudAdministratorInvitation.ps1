function Remove-CitrixCloudAdministratorInvitation
{
<#
    .SYNOPSIS
        Cancels a pending Citrix Cloud administrator invitation.

    .DESCRIPTION
        The Remove-CitrixCloudAdministratorInvitation cmdlet sends a DELETE request to the Citrix Cloud Administrators API (DeleteInvitation) and
        removes a pending user administrator invitation, identified by the email address that was invited.

        The API returns true when the invitation was removed. If it returns false, for example because there is no pending invitation for that
        address, the cmdlet writes a non-terminating error.

        The cmdlet asks for confirmation by default. Use -WhatIf to preview it.

        Authentication uses the session created by Connect-CitrixCloud (from the Citrix.Cloud.Authentication module). Run Connect-CitrixCloud first.

        Compatible with Windows PowerShell 5.1 and PowerShell 7+ (Windows, macOS, Linux).

    .PARAMETER Email
        The email address of the pending invitation.

    .PARAMETER PassThru
        Returns $true when the invitation was removed.

    .EXAMPLE
        PS C:\> Remove-CitrixCloudAdministratorInvitation -Email 'jenny.rosen@example.com' -WhatIf

        Shows what would be removed, without sending the request.

    .EXAMPLE
        PS C:\> Get-CitrixCloudAdministrator -All | Where-Object { $_.pending } | Remove-CitrixCloudAdministratorInvitation

        Cancels every pending invitation, with a confirmation prompt for each.

    .INPUTS
        System.String (Email, by property name)

    .OUTPUTS
        None, or System.Boolean with -PassThru

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        Get-CitrixCloudAdministrator

    .LINK
        Remove-CitrixCloudAdministrator

    .LINK
        New-CitrixCloudAdministrator

    .LINK
        Connect-CitrixCloud

    .LINK
        https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-administrators/overview.html
#>
    [CmdletBinding(PositionalBinding = $false, SupportsShouldProcess, ConfirmImpact = 'High', HelpUri = 'https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-administrators/overview.html')]
    [OutputType([void], [bool])]
    param
    (
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [ValidateNotNullOrEmpty()]
        [ValidateLength(1, 256)]
        [ValidatePattern('^[^@\s]+@[^@\s]+$')]
        [string]$Email,
        [switch]$PassThru
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = "DeleteInvitation"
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
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start process block (Email: $Email).")
            $headers = Get-CitrixAuthHeader
            $session = Get-CitrixCloudSession
            $uri = '{0}/administrators/invitations?email={1}' -f $session.BaseUri.TrimEnd('/'), [System.Uri]::EscapeDataString($Email)
            if (-not $PSCmdlet.ShouldProcess("Pending invitation for '$Email' in Citrix Cloud customer '$($session.CustomerId)'", 'Remove invitation'))
            {
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Skipped by ShouldProcess (-WhatIf or declined -Confirm).")
                return
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Request DELETE $uri (CustomerId: $($session.CustomerId)).")
            $response = Invoke-RestMethod -Uri $uri -Method Delete -Headers $headers -ErrorAction Stop
            if ($response -eq $false)
            {
                $failure = [System.Management.Automation.ErrorRecord]::new(
                    [System.InvalidOperationException]::new("No pending invitation was removed for '$Email'."),
                    'InvitationNotRemoved',
                    [System.Management.Automation.ErrorCategory]::ObjectNotFound,
                    $Email)
                $PSCmdlet.WriteError($failure)
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Error,The API returned false for '$Email'.")
            }
            else
            {
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Invitation for '$Email' removed.")
                if ($PassThru)
                {
                    $PSCmdlet.WriteObject($true)
                }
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
