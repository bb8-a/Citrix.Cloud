function New-CitrixCloudNotification
{
<#
    .SYNOPSIS
        Creates a notification that is shown to administrators in the Citrix Cloud console.

    .DESCRIPTION
        The New-CitrixCloudNotification cmdlet sends a POST request to the Citrix Cloud notifications API (CreateNotifcation) and
        creates a notification for the administrators of your Citrix Cloud customer. This is useful for surfacing events from your own
        automation (for example a failed scheduled task or a maintenance window) in the Citrix Cloud console.

        Authentication uses the session created by Connect-CitrixCloud (from the Citrix.Cloud.Authentication module). The API host
        (api.cloud.com or api.citrixcloud.jp) is taken from that session. Run Connect-CitrixCloud first.

        Compatible with Windows PowerShell 5.1 and PowerShell 7+ (Windows, macOS, Linux).

    .PARAMETER Title
        The notification title.

    .PARAMETER Description
        The notification description (the message body).

    .PARAMETER Component
        The component that raised the notification. Defaults to 'Citrix Cloud'.

    .PARAMETER Severity
        Information, Success, Warning, Error or Critical. Defaults to Information.

    .PARAMETER Priority
        Normal or High. Defaults to Normal.

    .PARAMETER LanguageTag
        The language of the title and description, for example en-US. Defaults to en-US.

    .PARAMETER DestinationAdmin
        Which administrators receive the notification. Defaults to '*' (all administrators).

    .PARAMETER EventId
        A unique identifier for the event. A new GUID is generated if omitted.

    .PARAMETER CreatedDate
        The time the event occurred. Sent in UTC. Defaults to now.

    .PARAMETER PassThru
        Returns the values that were sent (EventId, CreatedDate, Component, Severity, Priority, Title) and the API response, if any.

    .EXAMPLE
        PS C:\> New-CitrixCloudNotification -Title 'Maintenance window' -Description 'Connector patching starts at 22:00.'

        Sends an informational notification to all administrators.

    .EXAMPLE
        PS C:\> New-CitrixCloudNotification -Title 'Backup failed' -Description 'The nightly export failed.' -Severity Error -Priority High -PassThru

        Sends a high priority error notification and returns the EventId that was used.

    .EXAMPLE
        PS C:\> New-CitrixCloudNotification -Title 'Test' -Description 'Test message' -WhatIf

        Shows what would be sent without creating the notification.

    .INPUTS
        System.String (Title and Description, by property name)

    .OUTPUTS
        None by default.
        System.Management.Automation.PSCustomObject when -PassThru is used.

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        Get-CitrixCloudNotification

    .LINK
        Connect-CitrixCloud

    .LINK
        https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-notifications/apis.html#/Notifications/CreateNotifcation
#>
    [CmdletBinding(PositionalBinding = $false, SupportsShouldProcess, ConfirmImpact = 'Medium', HelpUri = 'https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-notifications/apis.html#/Notifications/CreateNotifcation')]
    [OutputType([void], [pscustomobject])]
    param
    (
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [ValidateNotNullOrEmpty()]
        [string]$Title,
        [Parameter(Mandatory, Position = 1, ValueFromPipelineByPropertyName)]
        [ValidateNotNullOrEmpty()]
        [string]$Description,
        [ValidateNotNullOrEmpty()]
        [string]$Component = 'Citrix Cloud',
        [ValidateSet('Information', 'Success', 'Warning', 'Error', 'Critical')]
        [string]$Severity = 'Information',
        [ValidateSet('Normal', 'High')]
        [string]$Priority = 'Normal',
        [ValidateNotNullOrEmpty()]
        [string]$LanguageTag = 'en-US',
        [ValidateNotNullOrEmpty()]
        [string]$DestinationAdmin = '*',
        [guid]$EventId = [guid]::NewGuid(),
        [datetime]$CreatedDate = [DateTime]::UtcNow,
        [switch]$PassThru
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = "CreateNotifcation"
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
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start process block (EventId: $EventId, Severity: $Severity, Priority: $Priority).")
            $headers = Get-CitrixAuthHeader
            $session = Get-CitrixCloudSession
            $uri = '{0}/notifications/' -f $session.BaseUri.TrimEnd('/')
            $createdText = $CreatedDate.ToUniversalTime().ToString("yyyy-MM-dd'T'HH:mm:ss.fff'Z'")
            $notification = [ordered]@{
                destinationAdmin = $DestinationAdmin
                component = $Component
                createdDate = $createdText
                eventId = $EventId.ToString()
                severity = $Severity
                priority = $Priority
                content = @(
                    [ordered]@{
                        languageTag = $LanguageTag
                        title = $Title
                        description = $Description
                    }
                )
            }
            $json = ConvertTo-Json -InputObject $notification -Depth 10
            if (-not $PSCmdlet.ShouldProcess("Citrix Cloud customer '$($session.CustomerId)' at '$uri'", "Create notification '$Title' (EventId $EventId)"))
            {
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Skipped by ShouldProcess (-WhatIf or declined -Confirm).")
                return
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Request POST $uri (CustomerId: $($session.CustomerId)).")
            # Send the body as UTF-8 bytes so non-ASCII text is not mangled by Windows PowerShell 5.1
            $bodyBytes = [System.Text.Encoding]::UTF8.GetBytes($json)
            $response = Invoke-RestMethod -Uri $uri -Method Post -Headers $headers -Body $bodyBytes -ContentType 'application/json; charset=utf-8' -ErrorAction Stop
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Notification created (EventId: $EventId).")
            if ($PassThru)
            {
                $PSCmdlet.WriteObject([pscustomobject]@{
                    EventId = $EventId
                    CreatedDate = $createdText
                    Component = $Component
                    Severity = $Severity
                    Priority = $Priority
                    Title = $Title
                    Response = $response
                })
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
