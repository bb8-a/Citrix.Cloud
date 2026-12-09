function Get-CitrixCloudLicenseUser
{
<#
    .SYNOPSIS
        Retrieves the users that consume Citrix DaaS licenses.

    .DESCRIPTION
        The Get-CitrixCloudLicenseUser cmdlet sends a GET request to the Citrix Cloud Licensing API and returns the users that consume Citrix DaaS licenses, with the total count and the list of consumers.

        By default it returns the user/device model users (Enterprise_UD_Users). With -Concurrent it returns the concurrent-user model users (Enterprise_CCU_Users) and can filter by -UserName. With -CspTenant it returns the users of a Citrix Service Provider tenant for one month (Csp_UD_Users); -Date is required there.

        Results are returned in pages. Use -Take and -Skip to page through large lists.

        The Licensing API is served from the "licensing" path of your Citrix Cloud API host (api.cloud.com, or api.citrixcloud.jp in the Japan region). The cmdlet uses the host of the
        Connect-CitrixCloud session; use -BaseUri to override it.

        Authentication uses the session created by Connect-CitrixCloud (from the Citrix.Cloud.Authentication module). Run Connect-CitrixCloud first.

        Compatible with Windows PowerShell 5.1 and PowerShell 7+ (Windows, macOS, Linux).

    .PARAMETER Concurrent
        Returns the users of the concurrent license model.

    .PARAMETER CspTenant
        Returns the users as a tenant of a Citrix Service Provider. Requires -Date.

    .PARAMETER Date
        The month to read. Only the year and month are used.

    .PARAMETER UserName
        Returns only this user.

    .PARAMETER Take
        The number of records to return.

    .PARAMETER Skip
        The number of records to skip, for paging.

    .PARAMETER OrderBy
        The property name to order by.

    .PARAMETER Desc
        Sorts in descending order.

    .PARAMETER CustomerId
        The customer ID sent in the Citrix-CustomerId header. Defaults to the customer ID of the current session.

    .PARAMETER BaseUri
        The base URI of the Licensing API, for example https://api.cloud.com/licensing. Defaults to the host of the current session plus /licensing.

    .EXAMPLE
        PS C:\> Get-CitrixCloudLicenseUser -Take 100 | Select-Object -ExpandProperty consumerList

        Returns the first 100 users that consume licenses.

    .EXAMPLE
        PS C:\> Get-CitrixCloudLicenseUser -Concurrent -UserName 'jsmith'

        Looks up one user in the concurrent license model.

    .EXAMPLE
        PS C:\> Get-CitrixCloudLicenseUser -CspTenant -Date (Get-Date).AddMonths(-1)

        Returns the users that consumed a license last month, as a Citrix Service Provider tenant.

    .INPUTS
        None

    .OUTPUTS
        System.Management.Automation.PSCustomObject (Citrix.Cloud.LicenseUser)

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        Connect-CitrixCloud

    .LINK
        https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-licensing/overview.html
#>
    [CmdletBinding(DefaultParameterSetName = 'Enterprise', PositionalBinding = $false, HelpUri = 'https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-licensing/overview.html')]
    [OutputType([pscustomobject])]
    param
    (
        [Parameter(ParameterSetName = 'Concurrent', Mandatory)]
        [switch]$Concurrent,
        [Parameter(ParameterSetName = 'CspTenant', Mandatory)]
        [switch]$CspTenant,
        [Parameter(ParameterSetName = 'CspTenant', Mandatory)]
        [datetime]$Date,
        [Parameter(ParameterSetName = 'Concurrent')]
        [Parameter(ParameterSetName = 'CspTenant')]
        [ValidateNotNullOrEmpty()]
        [string]$UserName,
        [Parameter()]
        [ValidateRange(1, 2147483647)]
        [int]$Take,
        [Parameter()]
        [ValidateRange(0, 2147483647)]
        [int]$Skip,
        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string]$OrderBy,
        [Parameter()]
        [switch]$Desc,
        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string]$CustomerId,
        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string]$BaseUri
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        switch ($PSCmdlet.ParameterSetName)
        {
            'Enterprise' { $operationId = "Enterprise_UD_Users"; $requestPath = '/license/enterprise/cloud/cvad/ud/users'; $dateFormat = '' }
            'Concurrent' { $operationId = "Enterprise_CCU_Users"; $requestPath = '/license/enterprise/cloud/cvad/ccu/current/users'; $dateFormat = '' }
            'CspTenant' { $operationId = "Csp_UD_Users"; $requestPath = '/license/csp/tenant/cloud/cvad/ud/users'; $dateFormat = 'yyyy-MM' }
        }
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
            # Get-CitrixAuthHeader throws a clear error if there is no session or the token has expired
            $headers = Get-CitrixAuthHeader
            $cloudSession = Get-CitrixCloudSession
            $effectiveCustomerId = $cloudSession.CustomerId
            if ($PSBoundParameters.ContainsKey('CustomerId'))
            {
                $effectiveCustomerId = $CustomerId
            }
            if ([string]::IsNullOrWhiteSpace([string]$effectiveCustomerId))
            {
                throw 'No customer ID is available. Use -CustomerId or connect with Connect-CitrixCloud -CustomerId.'
            }
            $root = '{0}/licensing' -f $cloudSession.BaseUri.TrimEnd('/')
            if ($PSBoundParameters.ContainsKey('BaseUri'))
            {
                $root = $BaseUri.TrimEnd('/')
            }
            $transactionId = [guid]::NewGuid().ToString()
            $headers['Citrix-CustomerId'] = [string]$effectiveCustomerId
            $headers['Citrix-TransactionId'] = $transactionId
            $query = [ordered]@{}
            if ($PSBoundParameters.ContainsKey('Date')) { $query['date'] = $Date.ToString($dateFormat, [System.Globalization.CultureInfo]::InvariantCulture) }
            if ($PSBoundParameters.ContainsKey('UserName')) { $query['userName'] = $UserName }
            if ($PSBoundParameters.ContainsKey('Take')) { $query['take'] = [string]$Take }
            if ($PSBoundParameters.ContainsKey('Skip')) { $query['skip'] = [string]$Skip }
            if ($PSBoundParameters.ContainsKey('OrderBy')) { $query['orderBy'] = $OrderBy }
            if ($PSBoundParameters.ContainsKey('Desc')) { $query['desc'] = 'true' }
            $uri = '{0}{1}' -f $root, $requestPath
            if ($query.Count -gt 0)
            {
                $pairs = New-Object System.Collections.Generic.List[string]
                foreach ($key in $query.Keys)
                {
                    $pairs.Add(('{0}={1}' -f [System.Uri]::EscapeDataString($key), [System.Uri]::EscapeDataString([string]$query[$key])))
                }
                $uri = '{0}?{1}' -f $uri, ($pairs -join '&')
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Request GET $uri (CustomerId: $effectiveCustomerId, TransactionId: $transactionId).")
            $response = Invoke-RestMethod -Uri $uri -Method Get -Headers $headers -ErrorAction Stop
            $count = 0
            foreach ($item in @($response))
            {
                if ($null -eq $item)
                {
                    continue
                }
                if ($item -is [System.Management.Automation.PSCustomObject])
                {
                    $item.PSObject.TypeNames.Insert(0, 'Citrix.Cloud.LicenseUser')
                }
                $PSCmdlet.WriteObject($item)
                $count++
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Returned $count object(s).")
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
