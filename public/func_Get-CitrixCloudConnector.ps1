function Get-CitrixCloudConnector
{
<#
    .SYNOPSIS
        Retrieves the Citrix Cloud Connectors (edge servers) for your Citrix Cloud customer.

    .DESCRIPTION
        The Get-CitrixCloudConnector cmdlet sends a GET request to the Citrix Cloud Connectors API (Connectors_GetAll) and returns
        every connector for the customer, including its FQDN, resource location, version, status, maintenance state and last contact
        time. The connector Id returned here is the EdgeServerId used by Get-CitrixCloudConnectorMetricData and the Id used by
        Remove-CitrixCloudConnector.

        Authentication uses the session created by Connect-CitrixCloud (from the Citrix.Cloud.Authentication module). The API host
        (api.cloud.com or api.citrixcloud.jp) and the Citrix-CustomerId header come from that session. Run Connect-CitrixCloud first.

        The API has no filter by name or ID, so use Where-Object for that (see the examples).

        Compatible with Windows PowerShell 5.1 and PowerShell 7+ (Windows, macOS, Linux).

    .PARAMETER Location
        Return only the connectors in this resource location (up to 256 characters).

    .PARAMETER ConnectorType
        Return only connectors of this type (up to 256 characters).

    .PARAMETER ExtendedData
        Ask the service for extended connector data.

    .PARAMETER RetrieveExpectedVersion
        Ask the service to include the expected (target) connector version, so you can see which connectors are out of date.

    .EXAMPLE
        PS C:\> Get-CitrixCloudConnector

        Returns all connectors for the customer.

    .EXAMPLE
        PS C:\> Get-CitrixCloudConnector -RetrieveExpectedVersion | Select-Object fqdn, location, status, currentVersion, expectedVersion, versionState

        Shows each connector with its current and expected version.

    .EXAMPLE
        PS C:\> Get-CitrixCloudConnector | Where-Object { $_.fqdn -like 'cc01*' } | Select-Object id, fqdn, lastContactDate

        Finds a connector by name and shows its ID and last contact time.

    .INPUTS
        None

    .OUTPUTS
        System.Management.Automation.PSCustomObject (Citrix.Cloud.Connector)

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        Remove-CitrixCloudConnector

    .LINK
        Get-CitrixCloudConnectorMetricData

    .LINK
        Connect-CitrixCloud

    .LINK
        https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-administrators/overview.html
#>
    [CmdletBinding(PositionalBinding = $false, HelpUri = 'https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-administrators/overview.html')]
    [OutputType([pscustomobject])]
    param
    (
        [ValidateLength(1, 256)]
        [string]$Location,
        [ValidateLength(1, 256)]
        [string]$ConnectorType,
        [switch]$ExtendedData,
        [switch]$RetrieveExpectedVersion
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = "Connectors_GetAll"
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
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start process block.")
            $headers = Get-CitrixAuthHeader
            $session = Get-CitrixCloudSession
            $query = [System.Collections.Generic.List[string]]::new()
            if ($PSBoundParameters.ContainsKey('Location'))
            {
                $query.Add('Location=' + [System.Uri]::EscapeDataString($Location))
            }
            if ($PSBoundParameters.ContainsKey('ConnectorType'))
            {
                $query.Add('ConnectorType=' + [System.Uri]::EscapeDataString($ConnectorType))
            }
            if ($ExtendedData)
            {
                $query.Add('ExtendedData=true')
            }
            if ($RetrieveExpectedVersion)
            {
                $query.Add('RetrieveExpectedVersion=true')
            }
            $uri = '{0}/connectors/' -f $session.BaseUri.TrimEnd('/')
            if ($query.Count -gt 0)
            {
                $uri = '{0}?{1}' -f $uri, ($query -join '&')
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Request GET $uri (CustomerId: $($session.CustomerId)).")
            $response = Invoke-RestMethod -Uri $uri -Method Get -Headers $headers -ErrorAction Stop
            $count = 0
            foreach ($item in @($response))
            {
                if ($null -eq $item)
                {
                    continue
                }
                $item.PSObject.TypeNames.Insert(0, 'Citrix.Cloud.Connector')
                $PSCmdlet.WriteObject($item)
                $count++
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Process block completed in $($sw.ElapsedMilliseconds) ms ($count connectors returned).")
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
