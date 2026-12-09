function Revoke-CitrixCloudLicense
{
<#
    .SYNOPSIS
        Releases the Citrix Cloud licenses held by users or devices.

    .DESCRIPTION
        The Revoke-CitrixCloudLicense cmdlet sends a POST request to the Citrix Cloud Licensing API and releases the user/device licenses that the given users or devices hold, so that the licenses become available again. It returns the released and failed consumers and the number released.

        -Product selects the service: Citrix DaaS (Enterprise_UD_Release), Citrix DaaS Standard for Azure (Enterprise_DaaS_Azure_UD_Release), Citrix Endpoint Management (Enterprise_CEM_UD_Release) or Citrix Secure Private Access (Enterprise_SPA_UD_Release).

        Releasing a license cannot be undone from this cmdlet. A released user or device takes a license again the next time it uses the service. The cmdlet asks for confirmation by default and supports -WhatIf. If some consumers cannot be released, a warning lists them and they are in the failedConsumers property of the result.

        The Licensing API is served from the "licensing" path of your Citrix Cloud API host (api.cloud.com, or api.citrixcloud.jp in the Japan region). The cmdlet uses the host of the
        Connect-CitrixCloud session; use -BaseUri to override it.

        Authentication uses the session created by Connect-CitrixCloud (from the Citrix.Cloud.Authentication module). Run Connect-CitrixCloud first.

        Compatible with Windows PowerShell 5.1 and PowerShell 7+ (Windows, macOS, Linux).

    .PARAMETER Product
        The product to release licenses for: CitrixDaaS (the default), DaaSForAzure (Citrix DaaS Standard for Azure), EndpointManagement or SecurePrivateAccess.

    .PARAMETER LicenseType
        The type of license to release: user or device.

    .PARAMETER Consumer
        The users or devices whose licenses are released.

    .PARAMETER ProductEdition
        The Citrix DaaS edition: XAXDFull or XAXDTrial. Only Citrix DaaS needs it.

    .PARAMETER IsDomainTruncated
        Whether the domain is truncated from the user names. Send it only when the API shows the user names without domain.

    .PARAMETER CustomerId
        The customer ID sent in the Citrix-CustomerId header. Defaults to the customer ID of the current session.

    .PARAMETER BaseUri
        The base URI of the Licensing API, for example https://api.cloud.com/licensing. Defaults to the host of the current session plus /licensing.

    .PARAMETER WhatIf
        Shows what would happen without sending the request.

    .PARAMETER Confirm
        Asks for confirmation before sending the request.

    .EXAMPLE
        PS C:\> Revoke-CitrixCloudLicense -LicenseType user -Consumer 'CORP\jsmith' -WhatIf

        Shows what would be released, without sending the request.

    .EXAMPLE
        PS C:\> Revoke-CitrixCloudLicense -Product SecurePrivateAccess -LicenseType device -Consumer 'PC-0042', 'PC-0043'

        Releases the Secure Private Access licenses of two devices, after confirmation.

    .EXAMPLE
        PS C:\> Revoke-CitrixCloudLicense -LicenseType user -Consumer (Get-Content .\inactive-users.txt) -Confirm:$false

        Releases the licenses of the users listed in a text file, one per line, without prompting.

    .INPUTS
        None

    .OUTPUTS
        System.Management.Automation.PSCustomObject (Citrix.Cloud.LicenseRelease)

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        Connect-CitrixCloud

    .LINK
        https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-licensing/overview.html
#>
    [CmdletBinding(PositionalBinding = $false, SupportsShouldProcess, ConfirmImpact = 'High', HelpUri = 'https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-licensing/overview.html')]
    [OutputType([pscustomobject])]
    param
    (
        [Parameter()]
        [ValidateSet('CitrixDaaS', 'DaaSForAzure', 'EndpointManagement', 'SecurePrivateAccess')]
        [string]$Product,
        [Parameter(Mandatory)]
        [ValidateSet('user', 'device')]
        [string]$LicenseType,
        [Parameter(Mandatory)]
        [Alias('UserName', 'DeviceName')]
        [ValidateNotNullOrEmpty()]
        [string[]]$Consumer,
        [Parameter()]
        [ValidateSet('XAXDFull', 'XAXDTrial')]
        [string]$ProductEdition,
        [Parameter()]
        [bool]$IsDomainTruncated,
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
        $operationId = "Enterprise_UD_Release"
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
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start process block (Product: $Product, LicenseType: $LicenseType).")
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
            $consumers = New-Object System.Collections.Generic.List[string]
            foreach ($entry in $Consumer)
            {
                $consumers.Add([string]$entry)
            }
            $bodyObject = [ordered]@{
                licenseType  = $LicenseType
                consumerList = @($consumers)
            }
            if ($PSBoundParameters.ContainsKey('ProductEdition')) { $bodyObject['productEdition'] = $ProductEdition }
            if ($PSBoundParameters.ContainsKey('IsDomainTruncated')) { $bodyObject['isDomainTruncated'] = $IsDomainTruncated }
            $requestPath = switch ($Product)
            {
                'DaaSForAzure'          { '/license/enterprise/cloud/daas/ud/licenserelease' }
                'EndpointManagement'    { '/license/enterprise/cloud/cem/ud/licenserelease' }
                'SecurePrivateAccess'   { '/license/enterprise/cloud/swa/ud/licenserelease' }
                default                 { '/license/enterprise/cloud/cvad/ud/licenserelease' }
            }
            $operationId = switch ($Product)
            {
                'DaaSForAzure'          { 'Enterprise_DaaS_Azure_UD_Release' }
                'EndpointManagement'    { 'Enterprise_CEM_UD_Release' }
                'SecurePrivateAccess'   { 'Enterprise_SPA_UD_Release' }
                default                 { 'Enterprise_UD_Release' }
            }
            $uri = '{0}{1}' -f $root, $requestPath
            $target = '{0} {1}(s) for {2}' -f $consumers.Count, $LicenseType, $Product
            if ($PSCmdlet.ShouldProcess($target, 'Release licenses'))
            {
                $json = $bodyObject | ConvertTo-Json -Depth 5 -Compress
                $bodyBytes = [System.Text.Encoding]::UTF8.GetBytes($json)
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Request POST $uri releasing $($consumers.Count) $LicenseType license(s) (CustomerId: $effectiveCustomerId, TransactionId: $transactionId).")
                $response = Invoke-RestMethod -Uri $uri -Method Post -Headers $headers -Body $bodyBytes -ContentType 'application/json; charset=utf-8' -ErrorAction Stop
                if ($null -ne $response)
                {
                    $response.PSObject.TypeNames.Insert(0, 'Citrix.Cloud.LicenseRelease')
                    $failedProperty = $response.PSObject.Properties['failedConsumers']
                    $failed = @()
                    if ($failedProperty)
                    {
                        $failed = @($failedProperty.Value | Where-Object { $_ })
                    }
                    if ($failed.Count -gt 0)
                    {
                        $PSCmdlet.WriteWarning(('{0} consumer(s) could not be released: {1}' -f $failed.Count, ($failed -join ', ')))
                    }
                    $PSCmdlet.WriteObject($response)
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
