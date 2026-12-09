function Remove-CitrixCloudConnector
{
<#
    .SYNOPSIS
        Deletes a Citrix Cloud Connector (edge server) from your Citrix Cloud customer.

    .DESCRIPTION
        The Remove-CitrixCloudConnector cmdlet sends a DELETE request to the Citrix Cloud Connectors API (Connectors_Delete) and removes
        the connector with the given Id. This cannot be undone: the connector must be reinstalled and re-registered to come back.

        Because it is destructive, the cmdlet asks for confirmation by default. Use -WhatIf to see what would be deleted, and
        -Confirm:$false to skip the prompt in automation.

        Authentication uses the session created by Connect-CitrixCloud (from the Citrix.Cloud.Authentication module). The API host
        (api.cloud.com or api.citrixcloud.jp) and the Citrix-CustomerId header come from that session. Run Connect-CitrixCloud first.

        Compatible with Windows PowerShell 5.1 and PowerShell 7+ (Windows, macOS, Linux).

    .PARAMETER Id
        The ID of the connector to delete. This is the id property returned by Get-CitrixCloudConnector.

    .PARAMETER Fqdn
        Optional. Used only to show the connector name in the confirmation prompt and verbose output. It is filled in automatically
        when connectors are piped from Get-CitrixCloudConnector.

    .PARAMETER PassThru
        Returns an object with the Id, Fqdn and Deleted result instead of nothing.

    .EXAMPLE
        PS C:\> Remove-CitrixCloudConnector -Id 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee' -WhatIf

        Shows what would be deleted without deleting anything.

    .EXAMPLE
        PS C:\> Get-CitrixCloudConnector | Where-Object { $_.fqdn -like 'oldcc*' } | Remove-CitrixCloudConnector

        Finds the connectors whose name starts with oldcc and deletes them, asking for confirmation for each one.

    .EXAMPLE
        PS C:\> Remove-CitrixCloudConnector -Id $id -Confirm:$false -PassThru

        Deletes the connector without prompting and returns the result.

    .INPUTS
        System.String (Id and Fqdn, by property name; also accepts the ConnectorId and EdgeServerId property names for Id)

    .OUTPUTS
        None by default.
        System.Management.Automation.PSCustomObject when -PassThru is used.

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        Get-CitrixCloudConnector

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
        [Alias('ConnectorId', 'EdgeServerId')]
        [ValidateNotNullOrEmpty()]
        [string]$Id,
        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Fqdn,
        [switch]$PassThru
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = "Connectors_Delete"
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
            $uri = '{0}/connectors/{1}' -f $session.BaseUri.TrimEnd('/'), [System.Uri]::EscapeDataString($Id)
            if ([string]::IsNullOrEmpty($Fqdn))
            {
                $label = $Id
            }
            else
            {
                $label = '{0} ({1})' -f $Fqdn, $Id
            }
            if (-not $PSCmdlet.ShouldProcess("Connector '$label' in Citrix Cloud customer '$($session.CustomerId)'", 'Delete connector'))
            {
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Skipped by ShouldProcess (-WhatIf or declined -Confirm) for '$label'.")
                return
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Request DELETE $uri (CustomerId: $($session.CustomerId)).")
            $result = Invoke-RestMethod -Uri $uri -Method Delete -Headers $headers -ErrorAction Stop
            # The API returns a boolean. An empty body on a 200 is treated as success.
            $deleted = ($null -eq $result) -or ([string]$result -ieq 'true')
            if ($deleted)
            {
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Connector deleted: $label.")
            }
            else
            {
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Error,The API reported that connector '$label' was not deleted.")
                $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new("Citrix Cloud reported that connector '$label' was not deleted."), 'CitrixCloudConnectorNotDeleted', [System.Management.Automation.ErrorCategory]::InvalidResult, $Id))
            }
            if ($PassThru)
            {
                $PSCmdlet.WriteObject([pscustomobject]@{
                    Id = $Id
                    Fqdn = $Fqdn
                    Deleted = $deleted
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
