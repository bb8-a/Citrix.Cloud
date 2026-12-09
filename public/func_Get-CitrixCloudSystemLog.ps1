function Get-CitrixCloudSystemLog
{
<#
    .SYNOPSIS
        Retrieves system log records of your Citrix Cloud customer.

    .DESCRIPTION
        The Get-CitrixCloudSystemLog cmdlet sends a GET request to the Citrix Cloud System Log API (GetRecords) and returns the change events that
        were recorded for the customer: who did what, to which resource, and when.

        Each record includes recordId, utcTimestamp, eventType, the actor (actorDisplayName, actorType), the target (targetDisplayName, targetType,
        targetEmail), beforeChanges and afterChanges, and the message. MessageText is added for convenience and holds the message in en-US (or the
        first language that is available).

        -StartDateTime and -EndDateTime limit the time range. A date without a time zone is treated as local time and converted to UTC. The API
        returns results in pages. Without -All you get one page and a verbose message when more is available; -All follows the continuation token
        until every page has been returned.

        The API has no server-side filters other than time. -EventType, -Actor and -Target filter the returned records on the client and accept wildcards.

        The spec lists the host api-us.cloud.com. This cmdlet uses the host of the Connect-CitrixCloud session instead, so it also works in other regions;
        use -BaseUri to override it.

        Authentication uses the session created by Connect-CitrixCloud (from the Citrix.Cloud.Authentication module). Run Connect-CitrixCloud first.

        Compatible with Windows PowerShell 5.1 and PowerShell 7+ (Windows, macOS, Linux).

    .PARAMETER StartDateTime
        Returns records from this time onward.

    .PARAMETER EndDateTime
        Returns records up to this time.

    .PARAMETER Limit
        The number of records to return per page.

    .PARAMETER ContinuationToken
        The continuation token from an earlier page, to continue from that point.

    .PARAMETER All
        Follows the continuation token and returns every page.

    .PARAMETER EventType
        Returns only records whose eventType matches this value. Wildcards are supported. Filters on the client.

    .PARAMETER Actor
        Returns only records whose actorDisplayName matches this value. Wildcards are supported. Filters on the client.

    .PARAMETER Target
        Returns only records whose targetDisplayName matches this value. Wildcards are supported. Filters on the client.

    .PARAMETER BaseUri
        The base URI of the Citrix Cloud API. Defaults to the host of the current session.

    .EXAMPLE
        PS C:\> Get-CitrixCloudSystemLog -StartDateTime (Get-Date).AddDays(-1) -All | Select-Object utcTimestamp, eventType, actorDisplayName, targetDisplayName, MessageText

        Shows everything that changed in the last day.

    .EXAMPLE
        PS C:\> Get-CitrixCloudSystemLog -StartDateTime (Get-Date).AddDays(-7) -All -Actor 'jenny*'

        Shows what one person changed in the last week.

    .EXAMPLE
        PS C:\> Get-CitrixCloudSystemLog -Limit 50 -Verbose

        Returns the first page of 50 records and reports in the verbose log whether more are available.

    .INPUTS
        None

    .OUTPUTS
        System.Management.Automation.PSCustomObject (Citrix.Cloud.SystemLogRecord)

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        Connect-CitrixCloud

    .LINK
        https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-systemlog/overview.html
#>
    [CmdletBinding(PositionalBinding = $false, HelpUri = 'https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-systemlog/overview.html')]
    [OutputType([pscustomobject])]
    param
    (
        [datetime]$StartDateTime,
        [datetime]$EndDateTime,
        [ValidateRange(1, 2147483647)]
        [int]$Limit,
        [ValidateNotNullOrEmpty()]
        [ValidateLength(1, 256)]
        [string]$ContinuationToken,
        [switch]$All,
        [ValidateNotNullOrEmpty()]
        [SupportsWildcards()]
        [string]$EventType,
        [ValidateNotNullOrEmpty()]
        [SupportsWildcards()]
        [string]$Actor,
        [ValidateNotNullOrEmpty()]
        [SupportsWildcards()]
        [string]$Target,
        [ValidateNotNullOrEmpty()]
        [string]$BaseUri
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = "GetRecords"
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
            if ($PSBoundParameters.ContainsKey('StartDateTime') -and $PSBoundParameters.ContainsKey('EndDateTime') -and $StartDateTime -gt $EndDateTime)
            {
                throw 'StartDateTime must be earlier than EndDateTime.'
            }
            $headers = Get-CitrixAuthHeader
            $session = Get-CitrixCloudSession
            $root = $session.BaseUri.TrimEnd('/')
            if ($PSBoundParameters.ContainsKey('BaseUri'))
            {
                $root = $BaseUri.TrimEnd('/')
            }
            $headers['Accept-Charset'] = 'utf-8'
            $query = [ordered]@{}
            if ($PSBoundParameters.ContainsKey('StartDateTime')) { $query['startDateTime'] = $StartDateTime.ToUniversalTime().ToString("yyyy-MM-dd'T'HH:mm:ss.fff'Z'") }
            if ($PSBoundParameters.ContainsKey('EndDateTime')) { $query['endDateTime'] = $EndDateTime.ToUniversalTime().ToString("yyyy-MM-dd'T'HH:mm:ss.fff'Z'") }
            if ($PSBoundParameters.ContainsKey('Limit')) { $query['limit'] = [string]$Limit }
            if ($PSBoundParameters.ContainsKey('ContinuationToken')) { $query['continuationToken'] = $ContinuationToken }
            $pageCount = 0
            $recordCount = 0
            while ($true)
            {
                $pairs = New-Object System.Collections.Generic.List[string]
                foreach ($key in $query.Keys)
                {
                    $pairs.Add(('{0}={1}' -f [System.Uri]::EscapeDataString($key), [System.Uri]::EscapeDataString([string]$query[$key])))
                }
                $uri = '{0}/systemlog/records' -f $root
                if ($pairs.Count -gt 0)
                {
                    $uri = '{0}?{1}' -f $uri, ($pairs -join '&')
                }
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Request GET $uri (CustomerId: $($session.CustomerId)).")
                $response = Invoke-RestMethod -Uri $uri -Method Get -Headers $headers -ErrorAction Stop
                $pageCount++
                $records = @(& $getProp $response 'items')
                foreach ($record in $records)
                {
                    if ($null -eq $record)
                    {
                        continue
                    }
                    if ($PSBoundParameters.ContainsKey('EventType') -and ((& $getProp $record 'eventType') -notlike $EventType))
                    {
                        continue
                    }
                    if ($PSBoundParameters.ContainsKey('Actor') -and ((& $getProp $record 'actorDisplayName') -notlike $Actor))
                    {
                        continue
                    }
                    if ($PSBoundParameters.ContainsKey('Target') -and ((& $getProp $record 'targetDisplayName') -notlike $Target))
                    {
                        continue
                    }
                    # The message is a set of language tags and texts; pick en-US, then en, then the first one
                    $messageText = $null
                    $message = & $getProp $record 'message'
                    if ($null -ne $message)
                    {
                        foreach ($languageTag in 'en-US', 'en')
                        {
                            $languageProperty = $message.PSObject.Properties[$languageTag]
                            if ($languageProperty)
                            {
                                $messageText = $languageProperty.Value
                                break
                            }
                        }
                        if ($null -eq $messageText)
                        {
                            $firstLanguage = $message.PSObject.Properties | Select-Object -First 1
                            if ($firstLanguage)
                            {
                                $messageText = $firstLanguage.Value
                            }
                        }
                    }
                    Add-Member -InputObject $record -NotePropertyName MessageText -NotePropertyValue $messageText -Force
                    $record.PSObject.TypeNames.Insert(0, 'Citrix.Cloud.SystemLogRecord')
                    $PSCmdlet.WriteObject($record)
                    $recordCount++
                }
                $token = & $getProp $response 'continuationToken'
                if ($All -and $token)
                {
                    $query['continuationToken'] = $token
                    $headers = Get-CitrixAuthHeader -ErrorAction Stop
                    $headers['Accept-Charset'] = 'utf-8'
                    $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Following continuation token for the next page (page $pageCount returned $($records.Count) records).")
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
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Returned $recordCount record(s) across $pageCount page(s).")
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
