function Get-CitrixCloudAdministrator
{
<#
    .SYNOPSIS
        Retrieves the administrators of your Citrix Cloud customer.

    .DESCRIPTION
        The Get-CitrixCloudAdministrator cmdlet sends a GET request to the Citrix Cloud Administrators API (FetchAdministrators) and returns the
        administrators of the customer: users, groups and service principals. Pending invitations are included, with the pending property set.

        Use -Type and -ProviderType to filter the list on the server. Use -Id to return one administrator by user ID; the API does not allow
        -Id together with the other filters, so it is in its own parameter set.

        The API returns results in pages. Without -All you get the first page and a verbose message when more is available. -All follows the
        continuation token until every page has been returned.

        Authentication uses the session created by Connect-CitrixCloud (from the Citrix.Cloud.Authentication module). The API host and the
        Citrix-CustomerId header come from that session. Run Connect-CitrixCloud first.

        Compatible with Windows PowerShell 5.1 and PowerShell 7+ (Windows, macOS, Linux).

    .PARAMETER Id
        The user ID of one user administrator to return. Cannot be combined with the other filters.

    .PARAMETER Type
        Returns only administrators of this type: AdministratorUser, AdministratorGroup or ServicePrincipal.

    .PARAMETER ProviderType
        Returns only administrators from this identity provider: Ad, AzureAd, CitrixSts or Google.

    .PARAMETER MaxItemCount
        The number of administrators to return per page.

    .PARAMETER ContinuationToken
        The continuation token from an earlier page, to continue from that point.

    .PARAMETER All
        Follows the continuation token and returns every page.

    .EXAMPLE
        PS C:\> Get-CitrixCloudAdministrator -All | Select-Object displayName, email, type, accessType, providerType, pending

        Lists every administrator with the main properties.

    .EXAMPLE
        PS C:\> Get-CitrixCloudAdministrator -Type ServicePrincipal -All

        Lists the service principals (API clients) of the customer.

    .EXAMPLE
        PS C:\> Get-CitrixCloudAdministrator -All | Where-Object { $_.pending }

        Shows administrators who have not accepted their invitation yet.

    .INPUTS
        None

    .OUTPUTS
        System.Management.Automation.PSCustomObject (Citrix.Cloud.Administrator)

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        Get-CitrixCloudAdministratorAccess

    .LINK
        New-CitrixCloudAdministrator

    .LINK
        Remove-CitrixCloudAdministrator

    .LINK
        Connect-CitrixCloud

    .LINK
        https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-administrators/overview.html
#>
    [CmdletBinding(DefaultParameterSetName = 'List', PositionalBinding = $false, HelpUri = 'https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-administrators/overview.html')]
    [OutputType([pscustomobject])]
    param
    (
        [Parameter(ParameterSetName = 'ById', Mandatory)]
        [Alias('UserId')]
        [ValidateNotNullOrEmpty()]
        [ValidateLength(1, 100)]
        [string]$Id,
        [Parameter(ParameterSetName = 'List')]
        [ValidateSet('AdministratorUser', 'AdministratorGroup', 'ServicePrincipal')]
        [string]$Type,
        [Parameter(ParameterSetName = 'List')]
        [ValidateSet('Ad', 'AzureAd', 'CitrixSts', 'Google')]
        [string]$ProviderType,
        [Parameter(ParameterSetName = 'List')]
        [ValidateRange(1, 100000)]
        [int]$MaxItemCount,
        [Parameter(ParameterSetName = 'List')]
        [ValidateNotNullOrEmpty()]
        [ValidateLength(1, 8192)]
        [string]$ContinuationToken,
        [Parameter(ParameterSetName = 'List')]
        [switch]$All
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = "FetchAdministrators"
        $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start $cmdName (ParameterSet: $($PSCmdlet.ParameterSetName)).")
        try
        {
            # Safe property reader so the function also works under Set-StrictMode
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
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start process block (All: $($All.IsPresent)).")
            $headers = Get-CitrixAuthHeader
            $session = Get-CitrixCloudSession
            $baseUri = $session.BaseUri.TrimEnd('/')
            $query = [ordered]@{}
            if ($PSBoundParameters.ContainsKey('Id')) { $query['id'] = $Id }
            if ($PSBoundParameters.ContainsKey('Type')) { $query['type'] = $Type }
            if ($PSBoundParameters.ContainsKey('ProviderType')) { $query['providerType'] = $ProviderType }
            if ($PSBoundParameters.ContainsKey('MaxItemCount')) { $query['maxItemCount'] = [string]$MaxItemCount }
            if ($PSBoundParameters.ContainsKey('ContinuationToken')) { $query['requestContinuation'] = $ContinuationToken }
            $pageCount = 0
            $itemCount = 0
            while ($true)
            {
                $pairs = New-Object System.Collections.Generic.List[string]
                foreach ($key in $query.Keys)
                {
                    $pairs.Add(('{0}={1}' -f [System.Uri]::EscapeDataString($key), [System.Uri]::EscapeDataString([string]$query[$key])))
                }
                $uri = '{0}/administrators/' -f $baseUri
                if ($pairs.Count -gt 0)
                {
                    $uri = '{0}?{1}' -f $uri, ($pairs -join '&')
                }
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Request GET $uri (CustomerId: $($session.CustomerId)).")
                $response = Invoke-RestMethod -Uri $uri -Method Get -Headers $headers -ErrorAction Stop
                $pageCount++
                $itemsProperty = $null
                if ($null -ne $response)
                {
                    $itemsProperty = $response.PSObject.Properties['items']
                }
                if ($itemsProperty)
                {
                    $items = @($itemsProperty.Value)
                }
                elseif ($null -ne $response)
                {
                    $items = @($response)
                }
                else
                {
                    $items = @()
                }
                foreach ($item in $items)
                {
                    if ($null -eq $item)
                    {
                        continue
                    }
                    $item.PSObject.TypeNames.Insert(0, 'Citrix.Cloud.Administrator')
                    $PSCmdlet.WriteObject($item)
                    $itemCount++
                }
                $token = & $getProp $response 'continuationToken'
                if ($All -and $token)
                {
                   # Refresh the header for the next page in case the token was renewed during a long run
                    $query['requestContinuation'] = $token
                    $headers = Get-CitrixAuthHeader -ErrorAction Stop
                    $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Following continuation token for the next page (page $pageCount returned $($items.Count) administrators).")
                }
                else
                {
                    if ($token)
                    {
                        $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,More results are available. Use -All to retrieve them.")
                    }
                    break
                }
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Returned $itemCount administrator(s) across $pageCount page(s).")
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
