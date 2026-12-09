function New-CitrixCloudWebhookSubscription
{
<#
    .SYNOPSIS
        Creates a Citrix Cloud webhook subscription.

    .DESCRIPTION
        The New-CitrixCloudWebhookSubscription cmdlet sends a POST request to the Citrix Cloud Webhooks API (Subscriptions_Create) and creates a
        subscription. Citrix Cloud then calls your URL, or sends to your Azure Service Bus topic, when an event of the chosen type occurs.

        Two kinds of subscription are supported, each in its own parameter set:
          Webhook      -Url is called when the event occurs. Use -AuthHeaders to send an authorization header with each delivery.
          ServiceBus   -ConnectionString is the connection string of the target Service Bus topic.

        -EventType is required. Use * to receive every event type. The same applies to -ChangeType, -Geo and -ResourceProvider, which are optional filters.

        -AuthHeaders and -ConnectionString are secrets. They are SecureString parameters, are converted to plain text only to build the request body,
        and are never written to the verbose log. The API may return them in its response, so do not log or store the output.

        The Webhooks API is served from webhooks.citrixworkspacesapi.net, which is a different host from the one in the Connect-CitrixCloud session.
        The cmdlet uses that host by default; use -BaseUri to override it.

        Authentication uses the session created by Connect-CitrixCloud (from the Citrix.Cloud.Authentication module). Run Connect-CitrixCloud first.

        Compatible with Windows PowerShell 5.1 and PowerShell 7+ (Windows, macOS, Linux).

    .PARAMETER CustomerId
        The customer ID used in the request path. Defaults to the customer ID of the current session.

    .PARAMETER SubscriptionCustomerId
        The customer the subscription receives events for, or * for all customers. Defaults to -CustomerId.

    .PARAMETER EventType
        The event type to receive, or * for all event types.

    .PARAMETER Url
        The URL that Citrix Cloud calls when the event occurs. Use an https URL.

    .PARAMETER AuthHeaders
        A SecureString holding the authorization header value sent with each delivery. Up to 8192 characters.

    .PARAMETER ConnectionString
        A SecureString holding the connection string of the target Service Bus topic, in the form key=value;key=value.

    .PARAMETER Description
        A description to help you identify the subscription. Up to 8192 characters. It cannot contain < > | or ^.

    .PARAMETER ChangeType
        The change type to receive, or * for all.

    .PARAMETER CustomerGeo
        The customer geo filter, or * for all geos.

    .PARAMETER Geo
        The geo to receive notifications for, or * for all.

    .PARAMETER ResourceProvider
        The resource provider to receive notifications for, or * for all.

    .PARAMETER RecommendedId
        A GUID to use as the subscription ID.

    .PARAMETER BaseUri
        The base URI of the Webhooks API. Defaults to https://webhooks.citrixworkspacesapi.net.

    .EXAMPLE
        PS C:\> New-CitrixCloudWebhookSubscription -EventType '*' -Url 'https://hooks.example.com/citrix' -Description 'All events to the ops hook' -WhatIf

        Shows what would be created, without sending the request.

    .EXAMPLE
        PS C:\> $secret = Read-Host -AsSecureString 'Authorization value'
        New-CitrixCloudWebhookSubscription -EventType 'Notifications' -Url 'https://hooks.example.com/citrix' -AuthHeaders $secret

        Creates a webhook that sends an authorization header with each delivery.

    .INPUTS
        None

    .OUTPUTS
        System.Management.Automation.PSCustomObject (Citrix.Cloud.WebhookSubscription)

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        Connect-CitrixCloud

    .LINK
        https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-webhook/citrix-cloud-event-and-webhook-subscription.html
#>
    [CmdletBinding(DefaultParameterSetName = 'Webhook', PositionalBinding = $false, SupportsShouldProcess, ConfirmImpact = 'Medium', HelpUri = 'https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-webhook/citrix-cloud-event-and-webhook-subscription.html')]
    [OutputType([pscustomobject])]
    param
    (
        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string]$CustomerId,
        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [ValidatePattern('^([a-zA-Z0-9]{1,12}|\*)$')]
        [string]$SubscriptionCustomerId,
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [ValidateLength(1, 256)]
        [string]$EventType,
        [Parameter(ParameterSetName = 'Webhook', Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$Url,
        [Parameter(ParameterSetName = 'Webhook')]
        [securestring]$AuthHeaders,
        [Parameter(ParameterSetName = 'ServiceBus', Mandatory)]
        [securestring]$ConnectionString,
        [ValidateLength(1, 8192)]
        [ValidatePattern('^[^<|^>]+$')]
        [string]$Description,
        [ValidateNotNullOrEmpty()]
        [ValidateLength(1, 256)]
        [string]$ChangeType,
        [ValidateNotNullOrEmpty()]
        [ValidateLength(1, 256)]
        [string]$CustomerGeo,
        [ValidateNotNullOrEmpty()]
        [ValidateLength(1, 256)]
        [string]$Geo,
        [ValidateNotNullOrEmpty()]
        [ValidateLength(1, 256)]
        [string]$ResourceProvider,
        [guid]$RecommendedId,
        [ValidateNotNullOrEmpty()]
        [string]$BaseUri = 'https://webhooks.citrixworkspacesapi.net'
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = "Subscriptions_Create"
        $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start $cmdName (ParameterSet: $($PSCmdlet.ParameterSetName)).")
        try
        {
            # Converts a SecureString to plain text only for the moment the request body is built
            $unsecure = {
                param([securestring]$Secret)
                $bstr = [System.IntPtr]::Zero
                try
                {
                    $bstr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($Secret)
                    [System.Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
                }
                finally
                {
                    if ($bstr -ne [System.IntPtr]::Zero)
                    {
                        [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
                    }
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
            $isServiceBus = ($PSCmdlet.ParameterSetName -eq 'ServiceBus')
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start process block (EventType: $EventType, SubscriptionType: $(if ($isServiceBus) { 'ServiceBusTopic' } else { 'Webhook' })).")
            $headers = Get-CitrixAuthHeader
            $session = Get-CitrixCloudSession
            $customer = $CustomerId
            if (-not $customer)
            {
                $customer = $session.CustomerId
            }
            $targetCustomer = $SubscriptionCustomerId
            if (-not $targetCustomer)
            {
                $targetCustomer = $customer
            }
            $uri = '{0}/{1}/subscriptions' -f $BaseUri.TrimEnd('/'), [System.Uri]::EscapeDataString($customer)
            $body = [ordered]@{
                customerId = $targetCustomer
                eventType  = $EventType
            }
            if ($isServiceBus)
            {
                $body['subscriptionType'] = 'ServiceBusTopic'
                $plainConnection = & $unsecure $ConnectionString
                if ($plainConnection -notmatch '^([^=;]+=[^=;]+)(;[^=;]+=[^;]+)*$')
                {
                    throw 'The connection string is not in the form key=value;key=value.'
                }
                if ($plainConnection.Length -gt 8192)
                {
                    throw 'The connection string is longer than 8192 characters.'
                }
                $body['connectionString'] = $plainConnection
            }
            else
            {
                $body['subscriptionType'] = 'Webhook'
                $body['url'] = $Url
                if ($Url -notmatch '^https://')
                {
                    $PSCmdlet.WriteWarning('The URL does not start with https://. Citrix Cloud sends event data to it, so use https.')
                }
                if ($PSBoundParameters.ContainsKey('AuthHeaders'))
                {
                    $plainHeaders = & $unsecure $AuthHeaders
                    if ($plainHeaders.Length -gt 8192)
                    {
                        throw 'The authorization header value is longer than 8192 characters.'
                    }
                    $body['authHeaders'] = $plainHeaders
                }
            }
            if ($PSBoundParameters.ContainsKey('Description'))      { $body['description']      = $Description }
            if ($PSBoundParameters.ContainsKey('ChangeType'))       { $body['changeType']       = $ChangeType }
            if ($PSBoundParameters.ContainsKey('CustomerGeo'))      { $body['customerGeo']      = $CustomerGeo }
            if ($PSBoundParameters.ContainsKey('Geo'))              { $body['geo']              = $Geo }
            if ($PSBoundParameters.ContainsKey('ResourceProvider')) { $body['resourceProvider'] = $ResourceProvider }
            if ($PSBoundParameters.ContainsKey('RecommendedId'))    { $body['recommendedIdGuid'] = $RecommendedId.ToString() }
            $target = if ($isServiceBus) { 'a Service Bus topic' } else { $Url }
            if (-not $PSCmdlet.ShouldProcess("Citrix Cloud customer '$customer' at '$uri'", "Create webhook subscription for event type '$EventType' to $target"))
            {
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Skipped by ShouldProcess (-WhatIf or declined -Confirm).")
                return
            }
            # The body holds secrets, so it is never written to the verbose log
            $json = ConvertTo-Json -InputObject $body -Depth 10
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Request POST $uri (CustomerId: $customer).")
            $bodyBytes = [System.Text.Encoding]::UTF8.GetBytes($json)
            $response = Invoke-RestMethod -Uri $uri -Method Post -Headers $headers -Body $bodyBytes -ContentType 'application/json; charset=utf-8' -ErrorAction Stop
            $json = $null
            $plainConnection = $null
            $plainHeaders = $null
            if ($null -ne $response)
            {
                $response.PSObject.TypeNames.Insert(0, 'Citrix.Cloud.WebhookSubscription')
                $PSCmdlet.WriteObject($response)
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
