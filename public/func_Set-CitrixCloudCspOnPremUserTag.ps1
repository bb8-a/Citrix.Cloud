function Set-CitrixCloudCspOnPremUserTag
{
<#
    .SYNOPSIS
        Links non-LAS-integrated Citrix Virtual Apps and Desktops users to a managed customer of a Citrix Service Provider.

    .DESCRIPTION
        The Set-CitrixCloudCspOnPremUserTag cmdlet sends a POST request to the Citrix Cloud Licensing API (Csp_CallHome_UserTagging) and links on-premises Citrix Virtual Apps and Desktops users, whose deployment is not integrated with License Activation Service (LAS), to one of the customers you manage as a Citrix Service Provider. Their license usage is then reported under that customer.

        The API answers 202 Accepted and returns no content, so the cmdlet returns nothing; use Get-CitrixCloudCspOnPremLicenseUsage later to see the result. The cmdlet supports -WhatIf and -Confirm.

        The Licensing API is served from the "licensing" path of your Citrix Cloud API host (api.cloud.com, or api.citrixcloud.jp in the Japan region). The cmdlet uses the host of the
        Connect-CitrixCloud session; use -BaseUri to override it.

        Authentication uses the session created by Connect-CitrixCloud (from the Citrix.Cloud.Authentication module). Run Connect-CitrixCloud first.

        Compatible with Windows PowerShell 5.1 and PowerShell 7+ (Windows, macOS, Linux).

    .PARAMETER User
        The non-LAS-integrated Citrix Virtual Apps and Desktops users to link to the customer.

    .PARAMETER OrgId
        The organization ID of the customer to link the users to.

    .PARAMETER CustomerId
        The customer ID sent in the Citrix-CustomerId header. Defaults to the customer ID of the current session.

    .PARAMETER BaseUri
        The base URI of the Licensing API, for example https://api.cloud.com/licensing. Defaults to the host of the current session plus /licensing.

    .PARAMETER WhatIf
        Shows what would happen without sending the request.

    .PARAMETER Confirm
        Asks for confirmation before sending the request.

    .EXAMPLE
        PS C:\> Set-CitrixCloudCspOnPremUserTag -OrgId 'contoso-org-id' -User 'CORP\jsmith', 'CORP\mlee' -WhatIf

        Shows which users would be linked to the customer, without sending the request.

    .EXAMPLE
        PS C:\> Set-CitrixCloudCspOnPremUserTag -OrgId 'contoso-org-id' -User (Get-Content .\contoso-users.txt)

        Links the users listed in a text file, one per line, to the customer, after confirmation.

    .INPUTS
        None

    .OUTPUTS
        None (None)

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        Connect-CitrixCloud

    .LINK
        https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-licensing/overview.html
#>
    [CmdletBinding(PositionalBinding = $false, SupportsShouldProcess, ConfirmImpact = 'Medium', HelpUri = 'https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-licensing/overview.html')]
    [OutputType([pscustomobject])]
    param
    (
        [Parameter(Mandatory)]
        [Alias('UserName')]
        [ValidateNotNullOrEmpty()]
        [string[]]$User,
        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string]$OrgId,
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
        $operationId = "Csp_CallHome_UserTagging"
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
            $userList = New-Object System.Collections.Generic.List[string]
            foreach ($entry in $User)
            {
                $userList.Add([string]$entry)
            }
            $uri = '{0}/license/csp/onpremise/cvad/usertagging' -f $root
            if ($PSBoundParameters.ContainsKey('OrgId'))
            {
                $uri = '{0}?orgId={1}' -f $uri, [System.Uri]::EscapeDataString($OrgId)
            }
            $target = '{0} user(s)' -f $userList.Count
            if ($PSBoundParameters.ContainsKey('OrgId'))
            {
                $target = '{0} to organization {1}' -f $target, $OrgId
            }
            if ($PSCmdlet.ShouldProcess($target, 'Link users to the managed customer'))
            {
                $json = ConvertTo-Json -InputObject @($userList) -Compress
                $bodyBytes = [System.Text.Encoding]::UTF8.GetBytes($json)
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Request POST $uri tagging $($userList.Count) user(s) (CustomerId: $effectiveCustomerId, TransactionId: $transactionId).")
                $null = Invoke-RestMethod -Uri $uri -Method Post -Headers $headers -Body $bodyBytes -ContentType 'application/json; charset=utf-8' -ErrorAction Stop
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,The request was accepted (HTTP 202). Tagging is processed by Citrix Cloud and may take time to show.")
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
