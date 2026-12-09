function Get-CitrixConnectivityAllowlist
{
<#
    .SYNOPSIS
        Retrieves the Citrix Cloud connectivity allowlist (FQDNs, IP/CIDR ranges and ports).

    .DESCRIPTION
        Calls GET /v2/allowlist (GetConnectivityAllowListV2) on the Citrix Connectivity AllowList API.
        The endpoint is public and does NOT require a bearer token, so no Connect-CitrixCloud session is needed.

        Returns the allowlist as canonical JSON (default) or in Zscaler Web Service Endpoint 1.3 format.
        Results can be filtered by geographic region and traffic direction.

        API limits: 5 requests per minute per source IP address. Use the returned ValidUntil
        (json) or UpdateInterval (zscaler) to decide when to re-fetch instead of polling.

        Compatible with Windows PowerShell 5.1 and PowerShell 7+ (Windows, macOS, Linux).

    .PARAMETER Region
        Which API host to call. AM, AP and EU use https://api.cloud.com/connectivity.
        JP uses https://api.citrixcloud.jp/connectivity. Default: AM.

    .PARAMETER CustomerId
        Citrix Cloud customer ID (1-12 alphanumeric characters). Replaces the CUSTOMER_ID placeholder
        in FQDNs. Required when Format is json. Optional for zscaler (placeholders become wildcards).

    .PARAMETER Format
        json (canonical, default) or zscaler.

    .PARAMETER Geo
        Geographic filter: us, eu, ap-s, jp or all (default).

    .PARAMETER Direction
        Traffic direction filter: inbound, outbound or all (default).

    .PARAMETER TransactionId
        Optional GUID sent as the Citrix-TransactionId header for tracing. A new GUID is generated if omitted.

    .PARAMETER Flatten
        json format only. Emits one row per FQDN or IP/CIDR instead of the nested response,
        which is convenient for Export-Csv or building firewall rules.

    .EXAMPLE
        PS C:\> Get-CitrixConnectivityAllowlist -CustomerId 'testcustomer'

        Retrieves the full allowlist (all geos, inbound and outbound) from the default AM host in the
        canonical JSON format. The customer ID replaces the CUSTOMER_ID placeholder in the FQDNs, so the
        returned host names are ready to use. No sign-in is needed because the endpoint is public.

    .EXAMPLE
        PS C:\> Get-CitrixConnectivityAllowlist -CustomerId 'testcustomer' -Geo us -Direction outbound -Flatten | Export-Csv .\citrix-outbound-us.csv -NoTypeInformation

        Retrieves only the outbound entries for the US geo, turns the nested response into one row per
        FQDN or IP/CIDR range, and saves the rows to a CSV file. Use this to build firewall rules or to
        hand a list to your network team.

    .EXAMPLE
        PS C:\> Get-CitrixConnectivityAllowlist -Format zscaler -Verbose

        Retrieves the allowlist in Zscaler Web Service Endpoint 1.3 format, which you can import into a
        Zscaler configuration. No customer ID is given, so the CUSTOMER_ID placeholders become wildcards.
        -Verbose writes the request log, including the transaction ID and the URI that was called.

    .EXAMPLE
        PS C:\> Get-CitrixConnectivityAllowlist -Region JP -CustomerId 'testcustomer' -Geo jp

        Calls the Japan host (https://api.citrixcloud.jp/connectivity) instead of the default one, and
        returns only the entries for the jp geo. Use this for Citrix Cloud accounts in the Japan region.

    .INPUTS
        System.String
        System.SwitchParameter
        System.Guid

    .OUTPUTS
        System.Management.Automation.PSObject

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        https://developer-docs.citrix.com/us/en/citrix-daas-service-apis/citrix-connectivity-allowlist-apis/apis.html#/AllowList%20Service%20V2/GetConnectivityAllowListV2
#>
    [CmdletBinding()]
    [CmdletBinding(PositionalBinding = $false, HelpUri = 'https://developer-docs.citrix.com/us/en/citrix-daas-service-apis/citrix-connectivity-allowlist-apis/apis.html#/AllowList%20Service%20V2/GetConnectivityAllowListV2')]
    [OutputType([System.Management.Automation.PSObject])]
    param
    (
        [Parameter(Position = 0)]
        [ValidateSet('AM', 'AP', 'EU', 'JP')]
        [string]$Region = 'AM',
        [Parameter(Position = 1)]
        [ValidatePattern('^[a-zA-Z0-9]{1,12}$')]
        [string]$CustomerId,
        [Parameter()]
        [ValidateSet('json', 'zscaler')]
        [string]$Format = 'json',
        [Parameter()]
        [ValidateSet('us', 'eu', 'ap-s', 'jp', 'all')]
        [string]$Geo = 'all',
        [Parameter()]
        [ValidateSet('inbound', 'outbound', 'all')]
        [string]$Direction = 'all',
        [Parameter()]
        [guid]$TransactionId,
        [Parameter()]
        [switch]$Flatten
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = "GetConnectivityAllowListV2"
        $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start $cmdName (ParameterSet: $($PSCmdlet.ParameterSetName)).")
        try
        {
            # Windows PowerShell 5.1 does not negotiate TLS 1.2 by default on older .NET configurations
            if ($PSVersionTable.PSVersion.Major -lt 6)
            {
                [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
            }
            if ($Region -eq 'JP')
            {
                $baseUrl = 'https://api.citrixcloud.jp/connectivity'
            }
            else
            {
                $baseUrl = 'https://api.cloud.com/connectivity'
            }
            $getProp = {
                param($InputObject, $Name)
                if ($null -ne $InputObject)
                {
                    $p = $InputObject.PSObject.Properties[$Name]
                    if ($p) { $p.Value }
                }
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Begin block completed in $($sw.ElapsedMilliseconds) ms (BaseUrl: $baseUrl).")
        }
        catch
        {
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
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start process block (Format: $Format, Geo: $Geo, Direction: $Direction).")
            if ($Format -eq 'json' -and [string]::IsNullOrEmpty($CustomerId))
            {
                throw [System.ArgumentException]::new("CustomerId is required when Format is 'json'.")
            }
            if ($Flatten -and $Format -ne 'json')
            {
                $PSCmdlet.WriteWarning("-Flatten only applies to Format 'json'; ignoring it.")
            }
            # Build the request
            $query = [System.Collections.Generic.List[string]]::new()
            $query.Add('format=' + [System.Uri]::EscapeDataString($Format))
            if (-not [string]::IsNullOrEmpty($CustomerId))
            {
                $query.Add('customerId=' + [System.Uri]::EscapeDataString($CustomerId))
            }
            $query.Add('geo=' + [System.Uri]::EscapeDataString($Geo))
            $query.Add('direction=' + [System.Uri]::EscapeDataString($Direction))
            $uri = '{0}/v2/allowlist?{1}' -f $baseUrl, ($query -join '&')
            if ($PSBoundParameters.ContainsKey('TransactionId'))
            {
                $txId = $TransactionId
            }
            else
            {
                $txId = [guid]::NewGuid()
            }
            $headers = @{
                'Citrix-TransactionId' = $txId.ToString()
                'Accept' = 'application/json'
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Request $uri (TransactionId: $txId).")
            $restParams = @{
                Uri = $uri
                Method = 'Get'
                Headers = $headers
                ErrorAction = 'Stop'
            }
            # Response headers (Last-Modified, Cache-Control) are only exposed by Invoke-RestMethod in PowerShell 7+
            if ($PSVersionTable.PSVersion.Major -ge 7)
            {
                $restParams['ResponseHeadersVariable'] = 'responseHeaders'
            }
            $body = Invoke-RestMethod @restParams
            $lastModified = $null
            $cacheControl = $null
            if ($responseHeaders)
            {
                if ($responseHeaders.ContainsKey('Last-Modified')) { $lastModified = [string]($responseHeaders['Last-Modified'] -join ',') }
                if ($responseHeaders.ContainsKey('Cache-Control')) { $cacheControl = [string]($responseHeaders['Cache-Control'] -join ',') }
            }
            else
            {
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Response headers not available in Windows PowerShell 5.1 (LastModified and CacheControl will be empty).")
            }
            if ($Format -eq 'json')
            {
                $meta = & $getProp $body 'meta'
                $services = @(& $getProp $body 'services')
                if ($Flatten)
                {
                    $rows = [System.Collections.Generic.List[object]]::new()
                    foreach ($svc in $services)
                    {
                        foreach ($ep in @(& $getProp $svc 'endpoints'))
                        {
                            $common = [ordered]@{
                                Service = & $getProp $svc 'name'
                                Direction = & $getProp $svc 'direction'
                                Geo = & $getProp $ep 'geo'
                            }
                            $tail = [ordered]@{
                                TcpPorts = & $getProp $svc 'tcpPorts'
                                UdpPorts = & $getProp $svc 'udpPorts'
                                Realtime = & $getProp $svc 'realtime'
                                Required = & $getProp $svc 'required'
                                Notes = & $getProp $svc 'notes'
                            }
                            foreach ($fqdn in @(& $getProp $ep 'fqdns'))
                            {
                                if ($fqdn)
                                {
                                    $row = [ordered]@{} + $common
                                    $row['Type'] = 'FQDN'
                                    $row['Value'] = $fqdn
                                    foreach ($k in $tail.Keys) { $row[$k] = $tail[$k] }
                                    $rows.Add([pscustomobject]$row)
                                }
                            }
                            foreach ($ip in @(& $getProp $ep 'ips'))
                            {
                                if ($ip)
                                {
                                    $row = [ordered]@{} + $common
                                    $row['Type'] = 'IP'
                                    $row['Value'] = $ip
                                    foreach ($k in $tail.Keys) { $row[$k] = $tail[$k] }
                                    $rows.Add([pscustomobject]$row)
                                }
                            }
                        }
                    }
                    $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Process block completed in $($sw.ElapsedMilliseconds) ms ($($rows.Count) rows flattened from $($services.Count) services).")
                    $PSCmdlet.WriteObject($rows.ToArray(), $true)
                }
                else
                {
                    $result = [pscustomobject][ordered]@{
                        Format = $Format
                        Geo = $Geo
                        Direction = $Direction
                        Version = & $getProp $meta 'version'
                        ValidUntil = & $getProp $meta 'validUntil'
                        LastModified = $lastModified
                        CacheControl = $cacheControl
                        TransactionId = $txId
                        Uri = $uri
                        Services = $services
                    }
                    $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Process block completed in $($sw.ElapsedMilliseconds) ms ($($services.Count) services, valid until $($result.ValidUntil)).")
                    $PSCmdlet.WriteObject($result)
                }
            }
            else
            {
                $usage = & $getProp $body 'usage'
                $services = @(& $getProp $body 'services')
                $ipv6Services = @(& $getProp $body 'ipv6_services')
                $result = [pscustomobject][ordered]@{
                    Format = $Format
                    Geo = $Geo
                    Direction = $Direction
                    UpdateInterval = & $getProp $usage 'update_interval'
                    LastModified = $lastModified
                    CacheControl = $cacheControl
                    TransactionId = $txId
                    Uri = $uri
                    Services = $services
                    Ipv6Services = $ipv6Services
                }
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Process block completed in $($sw.ElapsedMilliseconds) ms ($($services.Count) IPv4 services, $($ipv6Services.Count) IPv6 services, refresh every $($result.UpdateInterval) h).")
                $PSCmdlet.WriteObject($result)
            }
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
            if ($retryAfter) { $detail = '{0} (rate limit of 5 requests/minute/IP hit, retry after {1} s)' -f $detail, $retryAfter }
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