function Remove-CitrixCloudResourceLocation
{
<#
    .SYNOPSIS
        Deletes a resource location from Citrix Cloud.

    .DESCRIPTION
        The Remove-CitrixCloudResourceLocation cmdlet sends a DELETE request to the Citrix Cloud Resource Locations API
        (Locations_Delete) and removes the resource location with the given Id. This cannot be undone.

        Because it is destructive, the cmdlet asks for confirmation by default. Use -WhatIf to see what would be deleted, and
        -Confirm:$false to skip the prompt in automation.

        Authentication uses the session created by Connect-CitrixCloud (from the Citrix.Cloud.Authentication module). The API host
        (api.cloud.com or api.citrixcloud.jp) and the Citrix-CustomerId header come from that session. Run Connect-CitrixCloud first.

        Compatible with Windows PowerShell 5.1 and PowerShell 7+ (Windows, macOS, Linux).

    .PARAMETER Id
        The ID of the resource location to delete. This is the id property returned by Get-CitrixCloudResourceLocation.

    .PARAMETER Name
        Optional. Used only to show the resource location name in the confirmation prompt and verbose output. It is filled in
        automatically when resource locations are piped from Get-CitrixCloudResourceLocation.

    .PARAMETER PassThru
        Returns an object with the Id, Name and Deleted result instead of nothing.

    .EXAMPLE
        PS C:\> Remove-CitrixCloudResourceLocation -Id 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee' -WhatIf

        Shows what would be deleted without deleting anything.

    .EXAMPLE
        PS C:\> Get-CitrixCloudResourceLocation | Where-Object { $_.name -like 'Test*' } | Remove-CitrixCloudResourceLocation

        Finds the resource locations whose name starts with Test and deletes them, asking for confirmation for each one.

    .EXAMPLE
        PS C:\> Remove-CitrixCloudResourceLocation -Id $id -Confirm:$false -PassThru

        Deletes the resource location without prompting and returns the result.

    .INPUTS
        System.String (Id and Name, by property name; also accepts the ResourceLocationId property name for Id)

    .OUTPUTS
        None by default.
        System.Management.Automation.PSCustomObject when -PassThru is used.

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        Get-CitrixCloudResourceLocation

    .LINK
        New-CitrixCloudResourceLocation

    .LINK
        Set-CitrixCloudResourceLocation

    .LINK
        Connect-CitrixCloud

    .LINK
        https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-resource-locations/overview.html
#>
    [CmdletBinding(PositionalBinding = $false, SupportsShouldProcess, ConfirmImpact = 'High', HelpUri = 'https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-resource-locations/overview.html')]
    [OutputType([void], [pscustomobject])]
    param
    (
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [Alias('ResourceLocationId')]
        [ValidateNotNullOrEmpty()]
        [string]$Id,
        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Name,
        [switch]$PassThru
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = "Locations_Delete"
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
            $uri = '{0}/resourcelocations/{1}' -f $session.BaseUri.TrimEnd('/'), [System.Uri]::EscapeDataString($Id)
            if ([string]::IsNullOrEmpty($Name))
            {
                $label = $Id
            }
            else
            {
                $label = '{0} ({1})' -f $Name, $Id
            }
            if (-not $PSCmdlet.ShouldProcess("Resource location '$label' in Citrix Cloud customer '$($session.CustomerId)'", 'Delete resource location'))
            {
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Skipped by ShouldProcess (-WhatIf or declined -Confirm) for '$label'.")
                return
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Request DELETE $uri (CustomerId: $($session.CustomerId)).")
            # A successful delete returns 204 No Content, so there is no response body to read
            $null = Invoke-RestMethod -Uri $uri -Method Delete -Headers $headers -ErrorAction Stop
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Resource location deleted: $label.")
            if ($PassThru)
            {
                $PSCmdlet.WriteObject([pscustomobject]@{
                    Id = $Id
                    Name = $Name
                    Deleted = $true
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
