function Get-CitrixCloudLicenseHistory
{
<#
    .SYNOPSIS
        Retrieves the historical Citrix DaaS user/device license usage by month.

    .DESCRIPTION
        The Get-CitrixCloudLicenseHistory cmdlet sends a GET request to the Citrix Cloud Licensing API and returns the monthly historical Citrix DaaS user/device license usage between -StartDate and -EndDate. Only the year and month of the dates are used.

        By default it reads your own customer (Enterprise_UD_HistoricalUsage). Use -CspTenant as a tenant of a Citrix Service Provider (Csp_UD_HistoricalUsage), or -Customer as a partner to read one tenant (Partner_Tenant_UD_HistoricalUsage).

        The Licensing API is served from the "licensing" path of your Citrix Cloud API host (api.cloud.com, or api.citrixcloud.jp in the Japan region). The cmdlet uses the host of the
        Connect-CitrixCloud session; use -BaseUri to override it.

        Authentication uses the session created by Connect-CitrixCloud (from the Citrix.Cloud.Authentication module). Run Connect-CitrixCloud first.

        Compatible with Windows PowerShell 5.1 and PowerShell 7+ (Windows, macOS, Linux).

    .PARAMETER CspTenant
        Reads the history as a tenant of a Citrix Service Provider.

    .PARAMETER Customer
        The customer ID (CCID) of the tenant to read, from the partner's view. Selects the partner API.

    .PARAMETER StartDate
        The first month to return. Only the year and month are used.

    .PARAMETER EndDate
        The last month to return. Only the year and month are used.

    .PARAMETER CustomerId
        The customer ID sent in the Citrix-CustomerId header. Defaults to the customer ID of the current session.

    .PARAMETER BaseUri
        The base URI of the Licensing API, for example https://api.cloud.com/licensing. Defaults to the host of the current session plus /licensing.

    .EXAMPLE
        PS C:\> Get-CitrixCloudLicenseHistory -StartDate (Get-Date).AddMonths(-6) -EndDate (Get-Date)

        Returns the license usage of the last six months.

    .EXAMPLE
        PS C:\> Get-CitrixCloudLicenseHistory -Customer 1a2b3c4d5e6f -StartDate '2026-01-01' -EndDate '2026-06-01'

        Returns the first half of 2026 for one tenant, from the partner view.

    .INPUTS
        None

    .OUTPUTS
        System.Management.Automation.PSCustomObject (Citrix.Cloud.LicenseHistory)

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
        [Parameter(ParameterSetName = 'CspTenant', Mandatory)]
        [switch]$CspTenant,
        [Parameter(ParameterSetName = 'Partner', Mandatory)]
        [Alias('TenantCustomerId')]
        [ValidateNotNullOrEmpty()]
        [string]$Customer,
        [Parameter(Mandatory)]
        [datetime]$StartDate,
        [Parameter(Mandatory)]
        [datetime]$EndDate,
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
            'Enterprise' { $operationId = "Enterprise_UD_HistoricalUsage"; $requestPath = '/license/enterprise/cloud/cvad/ud/historicalusage'; $dateFormat = 'yyyy-MM' }
            'CspTenant' { $operationId = "Csp_UD_HistoricalUsage"; $requestPath = '/license/csp/tenant/cloud/cvad/ud/historicalusage'; $dateFormat = 'yyyy-MM' }
            'Partner' { $operationId = "Partner_Tenant_UD_HistoricalUsage"; $requestPath = '/license/partner/tenant/cloud/cvad/ud/historicalusage'; $dateFormat = 'yyyy-MM' }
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
            if ($PSBoundParameters.ContainsKey('Customer')) { $query['customer'] = $Customer }
            if ($PSBoundParameters.ContainsKey('StartDate')) { $query['startDate'] = $StartDate.ToString($dateFormat, [System.Globalization.CultureInfo]::InvariantCulture) }
            if ($PSBoundParameters.ContainsKey('EndDate')) { $query['endDate'] = $EndDate.ToString($dateFormat, [System.Globalization.CultureInfo]::InvariantCulture) }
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
                    $item.PSObject.TypeNames.Insert(0, 'Citrix.Cloud.LicenseHistory')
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
