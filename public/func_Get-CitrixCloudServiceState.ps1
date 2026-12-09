function Get-CitrixCloudServiceState
{
<#
    .SYNOPSIS
        Retrieves the service entitlement states of a Citrix Cloud customer.

    .DESCRIPTION
        The Get-CitrixCloudServiceState cmdlet sends a GET request to the Citrix Cloud Core API (ServiceState_GetAll) and returns one
        object per Citrix Cloud service the customer has an entitlement state for.

        Each result includes serviceName, state, type, quantity, daysToExpiration, notificationsDisabled and futureEntitlementStartDate.
        The state is one of NotOnboarded, Expired, Default, Production, ProductionTrial, PartnerProduction, PartnerProductionTrial and
        the related Pending, Approved, Denied and Deleted values from the API.

        The API has no server-side filters, so -ServiceName, -State and -Type filter the returned list on the client.

        The Core API is served from core.citrixworkspacesapi.net, which is a different host from the one in the Connect-CitrixCloud
        session. This cmdlet therefore uses that host by default. Use -BaseUri to override it. The customer ID defaults to the one in the
        session; use -CustomerId to query another customer you have access to.

        Authentication uses the session created by Connect-CitrixCloud (from the Citrix.Cloud.Authentication module). Run
        Connect-CitrixCloud first.

        Compatible with Windows PowerShell 5.1 and PowerShell 7+ (Windows, macOS, Linux).

    .PARAMETER CustomerId
        The Citrix Cloud customer ID to query. Defaults to the customer ID of the current session.

    .PARAMETER BaseUri
        The base URI of the Citrix Cloud Core API. Defaults to https://core.citrixworkspacesapi.net.

    .PARAMETER ServiceName
        Returns only services whose serviceName matches this value. Wildcards are supported (for example 'xen*').

    .PARAMETER State
        Returns only services in one of these entitlement states.

    .PARAMETER Type
        Returns only services with one of these entitlement types.

    .EXAMPLE
        PS C:\> Get-CitrixCloudServiceState

        Returns the entitlement state of every service for the connected customer.

    .EXAMPLE
        PS C:\> Get-CitrixCloudServiceState -State Production, ProductionTrial | Select-Object serviceName, state, quantity, daysToExpiration

        Lists the services that are in production or in a production trial, with their quantity and days until expiration.

    .EXAMPLE
        PS C:\> Get-CitrixCloudServiceState -ServiceName '*desktop*'

        Returns services whose name contains "desktop".

    .INPUTS
        None

    .OUTPUTS
        System.Management.Automation.PSCustomObject (Citrix.Cloud.ServiceState)

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        Connect-CitrixCloud

    .LINK
        https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-service-entitlement/determine-service-entitlement-status-for-a-custome.html
#>
    [CmdletBinding(PositionalBinding = $false, HelpUri = 'https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-service-entitlement/determine-service-entitlement-status-for-a-custome.html')]
    [OutputType([pscustomobject])]
    param
    (
        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string]$CustomerId,
        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string]$BaseUri = 'https://core.citrixworkspacesapi.net',
        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [SupportsWildcards()]
        [string]$ServiceName,
        [Parameter()]
        [ValidateSet('NotOnboarded', 'Expired', 'Default','ProductionTrialDenied', 'ProductionTrialPending', 'ProductionTrialApproved', 'ProductionTrial', 'ProductionTrialDeleted','ProductionPending', 'Production','PartnerProductionTrialDenied', 'PartnerProductionTrialPending', 'PartnerProductionTrialApproved', 'PartnerProductionTrial', 'PartnerProductionTrialDeleted','PartnerProductionPending', 'PartnerProduction','NotOnboardedTrialPending')]
        [string[]]$State,
        [Parameter()]
        [ValidateSet('ProductionTrial', 'Production', 'PartnerProductionTrial', 'PartnerProduction', 'Default')]
        [string[]]$Type
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = "ServiceState_GetAll"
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
            $customer = $CustomerId
            if (-not $customer)
            {
                $customer = $session.CustomerId
            }
            $uri = '{0}/{1}/servicestates' -f $BaseUri.TrimEnd('/'), [System.Uri]::EscapeDataString($customer)
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Request GET $uri (CustomerId: $customer).")
            $response = Invoke-RestMethod -Uri $uri -Method Get -Headers $headers -ErrorAction Stop
            # ServiceState_GetAll wraps the list in an items property
            $services = @(& $getProp $response 'items')
            $count = 0
            foreach ($service in $services)
            {
                if ($null -eq $service)
                {
                    continue
                }
                if ($PSBoundParameters.ContainsKey('ServiceName') -and ((& $getProp $service 'serviceName') -notlike $ServiceName))
                {
                    continue
                }
                if ($PSBoundParameters.ContainsKey('State') -and ((& $getProp $service 'state') -notin $State))
                {
                    continue
                }
                if ($PSBoundParameters.ContainsKey('Type') -and ((& $getProp $service 'type') -notin $Type))
                {
                    continue
                }
                $service.PSObject.TypeNames.Insert(0, 'Citrix.Cloud.ServiceState')
                $PSCmdlet.WriteObject($service)
                $count++
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Process block completed in $($sw.ElapsedMilliseconds) ms ($count service state(s) returned of $($services.Count)).")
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
