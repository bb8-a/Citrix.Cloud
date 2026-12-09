function Get-CitrixCloudResourceLocation
{
<#
    .SYNOPSIS
        Retrieves the Citrix Cloud resource locations for your Citrix Cloud customer.

    .DESCRIPTION
        The Get-CitrixCloudResourceLocation cmdlet sends a GET request to the Citrix Cloud Resource Locations API and returns the
        resource locations for the customer. Without parameters it returns all of them (Locations_GetAll). With -Id it returns one
        resource location (Locations_Get).

        Each result includes the id, name, internalOnly, timeZone and readOnly properties. A readOnly resource location is managed by
        Citrix.

        The API has no filter by name, so use Where-Object for that (see the examples).

        Authentication uses the session created by Connect-CitrixCloud (from the Citrix.Cloud.Authentication module). The API host
        (api.cloud.com or api.citrixcloud.jp) and the Citrix-CustomerId header come from that session. Run Connect-CitrixCloud first.

        Compatible with Windows PowerShell 5.1 and PowerShell 7+ (Windows, macOS, Linux).

    .PARAMETER Id
        The ID of the resource location to return.

    .EXAMPLE
        PS C:\> Get-CitrixCloudResourceLocation

        Returns all resource locations for the customer.

    .EXAMPLE
        PS C:\> Get-CitrixCloudResourceLocation -Id 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'

        Returns a single resource location.

    .EXAMPLE
        PS C:\> Get-CitrixCloudResourceLocation | Where-Object { $_.name -like 'Toronto*' } | Select-Object id, name, timeZone, internalOnly

        Finds resource locations by name and shows their ID, time zone and connectivity setting.

    .INPUTS
        System.String (Id, by property name; also accepts the ResourceLocationId property name)

    .OUTPUTS
        System.Management.Automation.PSCustomObject (Citrix.Cloud.ResourceLocation)

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        New-CitrixCloudResourceLocation

    .LINK
        Set-CitrixCloudResourceLocation

    .LINK
        Remove-CitrixCloudResourceLocation

    .LINK
        Connect-CitrixCloud

    .LINK
        https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-resource-locations/overview.html
#>
    [CmdletBinding(DefaultParameterSetName = 'All', PositionalBinding = $false, HelpUri = 'https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-resource-locations/overview.html')]
    [OutputType([pscustomobject])]
    param
    (
        [Parameter(ParameterSetName = 'ById', Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [Alias('ResourceLocationId')]
        [ValidateNotNullOrEmpty()]
        [string]$Id
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        if ($PSCmdlet.ParameterSetName -eq 'ById')
        {
            $operationId = "Locations_Get"
        }
        else
        {
            $operationId = "Locations_GetAll"
        }
        $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start $cmdName (ParameterSet: $($PSCmdlet.ParameterSetName)).")
        try
        {
            $getProp = {
                param($InputObject, $Name)
                if ($null -ne $InputObject)
                {
                    $p = $InputObject.PSObject.Properties[$Name]
                    if ($p) { $p.Value }
                }
            }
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
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start process block.")
            $headers = Get-CitrixAuthHeader
            $session = Get-CitrixCloudSession
            $baseUri = $session.BaseUri.TrimEnd('/')
            if ($PSCmdlet.ParameterSetName -eq 'ById')
            {
                $uri = '{0}/resourcelocations/{1}' -f $baseUri, [System.Uri]::EscapeDataString($Id)
            }
            else
            {
                $uri = '{0}/resourcelocations/' -f $baseUri
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Request GET $uri (CustomerId: $($session.CustomerId)).")
            $response = Invoke-RestMethod -Uri $uri -Method Get -Headers $headers -ErrorAction Stop
            if ($PSCmdlet.ParameterSetName -eq 'ById')
            {
                $locations = @($response)
            }
            else
            {
                # Locations_GetAll wraps the list in an items property
                $locations = @(& $getProp $response 'items')
            }
            $count = 0
            foreach ($location in $locations)
            {
                if ($null -eq $location)
                {
                    continue
                }
                $location.PSObject.TypeNames.Insert(0, 'Citrix.Cloud.ResourceLocation')
                $PSCmdlet.WriteObject($location)
                $count++
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Process block completed in $($sw.ElapsedMilliseconds) ms ($count resource location(s) returned).")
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
