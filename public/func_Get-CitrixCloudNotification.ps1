function Get-CitrixCloudNotification
{
<#
    .SYNOPSIS
        Retrieves notifications from Citrix Cloud.

    .DESCRIPTION
        The Get-CitrixCloudNotification cmdlet sends a GET request to the Citrix Cloud notifications API and returns the notifications
        as objects. Notifications describe events and issues affecting cloud components (warnings, errors and informational messages),
        which helps administrators monitor their environment.

        By default one page of results is returned. Use -All to follow continuation tokens and return every matching notification.

        Authentication uses the session created by Connect-CitrixCloud (from the Citrix.Cloud.Authentication module). The API host
        (api.cloud.com or api.citrixcloud.jp) is taken from that session. Run Connect-CitrixCloud first.

        Compatible with Windows PowerShell 5.1 and PowerShell 7+ (Windows, macOS, Linux).

    .PARAMETER Id
        Return a specific notification by ID.

    .PARAMETER Component
        Filter by the component that raised the notification, for example 'Citrix Cloud Connector'.

    .PARAMETER Severity
        Filter by severity: Information, Success, Warning, Error or Critical.

    .PARAMETER Priority
        Filter by priority, for example Normal or High.

    .PARAMETER Category
        Filter by category, for example BusinessRules_ConnectorOffline.

    .PARAMETER NotificationState
        Active or Archived.

    .PARAMETER Take
        Page size (number of notifications requested per call).

    .PARAMETER ContinuationToken
        Resume from a continuation token returned by an earlier call.

    .PARAMETER ExternalId
        Filter by the external ID that was supplied when the notification was created.

    .PARAMETER ForConnectedCustomer
        Include notifications for connected customers.

    .PARAMETER ConnectedCustomer
        Filter by connected customer ID.

    .PARAMETER UserId
        Filter by administrator user ID.

    .PARAMETER All
        Follow continuation tokens and return all matching notifications.

    .EXAMPLE
        PS C:\> Get-CitrixCloudNotification -Severity Warning, Critical -Take 50

        Returns the first page (up to 50) of warning and critical notifications.

    .EXAMPLE
        PS C:\> Get-CitrixCloudNotification -Component 'Citrix Cloud Connector' -All | Select-Object createdDate, severity, title

        Returns every connector notification and shows the date, severity and title.

    .INPUTS
        System.String (Id and Component, by property name)

    .OUTPUTS
        System.Management.Automation.PSCustomObject (Citrix.Cloud.Notification)

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        New-CitrixCloudNotification

    .LINK
        Connect-CitrixCloud

    .LINK
        https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-notifications/apis.html#/Notifications/GetNotifcations
#>
    [CmdletBinding(PositionalBinding = $false, HelpUri = 'https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-notifications/apis.html#/Notifications/GetNotifcations')]
    [OutputType([pscustomobject])]
    param
    (
        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Id,
        [Parameter(ValueFromPipelineByPropertyName)]
        [string[]]$Component,
        [ValidateSet('Information', 'Success', 'Warning', 'Error', 'Critical')]
        [string[]]$Severity,
        [ArgumentCompleter({ 'Normal', 'High' })]
        [string[]]$Priority,
        [ArgumentCompleter({ 'BusinessRules_ConnectivityCheckFailed', 'BusinessRules_ConnectorOffline', 'ConnectorsUpdateInProgress', 'ConnectorsUpdateSchedule', 'ConnectorsUpdateSuccessful', 'cwc', 'Entitlement' })]
        [string[]]$Category,
        [ValidateSet('Active', 'Archived')]
        [string]$NotificationState,
        [ValidateRange(1, 1000)]
        [int]$Take,
        [string]$ContinuationToken,
        [string]$ExternalId,
        [switch]$ForConnectedCustomer,
        [string]$ConnectedCustomer,
        [string]$UserId,
        [switch]$All
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = "GetNotifcations"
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
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start process block (All: $($All.IsPresent)).")
            # Query keys follow the names used by the notifications API
            $query = [ordered]@{}
            if ($PSBoundParameters.ContainsKey('Id')) { $query['Id'] = $Id }
            if ($PSBoundParameters.ContainsKey('Component')) { $query['Components'] = $Component }
            if ($PSBoundParameters.ContainsKey('Severity')) { $query['Severities'] = $Severity }
            if ($PSBoundParameters.ContainsKey('Priority')) { $query['Priorities'] = $Priority }
            if ($PSBoundParameters.ContainsKey('Category')) { $query['Categories'] = $Category }
            if ($PSBoundParameters.ContainsKey('NotificationState')) { $query['NotificationState'] = $NotificationState }
            if ($PSBoundParameters.ContainsKey('Take')) { $query['Take'] = $Take }
            if ($PSBoundParameters.ContainsKey('ContinuationToken')) { $query['ContinuationToken'] = $ContinuationToken }
            if ($PSBoundParameters.ContainsKey('ExternalId')) { $query['ExternalId'] = $ExternalId }
            if ($ForConnectedCustomer) { $query['ForConnectedCustomerFlag'] = $true }
            if ($PSBoundParameters.ContainsKey('ConnectedCustomer')) { $query['ConnectedCustomer'] = $ConnectedCustomer }
            if ($PSBoundParameters.ContainsKey('UserId')) { $query['UserId'] = $UserId }
            $headers = Get-CitrixAuthHeader
            $session = Get-CitrixCloudSession
            $baseUri = $session.BaseUri.TrimEnd('/')
            $pageCount = 0
            $itemCount = 0
            while ($true)
            {
                # Multi-value filters are sent as repeated keys (Severities=Warning&Severities=Critical)
                $pairs = [System.Collections.Generic.List[string]]::new()
                foreach ($key in $query.Keys)
                {
                    foreach ($value in @($query[$key]))
                    {
                        if ($value -is [bool])
                        {
                            $text = $value.ToString().ToLowerInvariant()
                        }
                        else
                        {
                            $text = [string]$value
                        }
                        $pairs.Add('{0}={1}' -f [System.Uri]::EscapeDataString($key), [System.Uri]::EscapeDataString($text))
                    }
                }
                $uri = '{0}/notifications/' -f $baseUri
                if ($pairs.Count -gt 0)
                {
                    $uri = '{0}?{1}' -f $uri, ($pairs -join '&')
                }
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Request GET $uri (CustomerId: $($session.CustomerId)).")
                $response = Invoke-RestMethod -Uri $uri -Method Get -Headers $headers -ErrorAction Stop
                $pageCount++
                $items = @(& $getProp $response 'Items')
                foreach ($item in $items)
                {
                    $item.PSObject.TypeNames.Insert(0, 'Citrix.Cloud.Notification')
                    $PSCmdlet.WriteObject($item)
                    $itemCount++
                }
                $token = & $getProp $response 'ContinuationToken'
                if ($All -and $token)
                {
                    $query['ContinuationToken'] = $token
                    $headers = Get-CitrixAuthHeader -ErrorAction Stop
                    $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Following continuation token for the next page (page $pageCount returned $($items.Count) notifications).")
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
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Process block completed in $($sw.ElapsedMilliseconds) ms ($itemCount notifications across $pageCount page(s)).")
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
