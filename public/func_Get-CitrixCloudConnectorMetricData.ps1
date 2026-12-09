function Get-CitrixCloudConnectorMetricData
{
<#
    .SYNOPSIS
        Retrieves CPU, memory, network and disk metric data for a Citrix Cloud Connector.

    .DESCRIPTION
        The Get-CitrixCloudConnectorMetricData cmdlet sends a GET request to the Citrix Cloud Connector Health Data API
        (MetricData_FetchMetricDataAsync) and returns the metric data for one connector (edge server). The response contains cpuData,
        memoryData, networkData and diskData, and, with -RetrieveProvidersData, providersData for the providers running on the connector.

        Use -Flatten to get one row per data point, which is convenient for Export-Csv or charting.

        Authentication uses the session created by Connect-CitrixCloud (from the Citrix.Cloud.Authentication module). The API host
        (api.cloud.com or api.citrixcloud.jp) and the Citrix-CustomerId header come from that session. Run Connect-CitrixCloud first.

        Compatible with Windows PowerShell 5.1 and PowerShell 7+ (Windows, macOS, Linux).

    .PARAMETER EdgeServerId
        The unique ID of the connector (edge server).

    .PARAMETER NumberOfDays
        Number of days of data to return. If omitted, the service default is used.

    .PARAMETER DataAggregationTime
        Aggregation interval for the data: OneHour, SixHours or OneDay. If omitted, the service default is used.

    .PARAMETER RetrieveProvidersData
        Also return the metric data for the providers running on the connector (providersData).

    .PARAMETER Flatten
        Emits one row per data point (EdgeServerId, Source, Provider, Group, Identifier, Subtype, Unit, Alert, ChartType, MaxValue,
        Key, Value) instead of the nested response. Key is the key of the data map for that metric.

    .EXAMPLE
        PS C:\> Get-CitrixCloudConnectorMetricData -EdgeServerId 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee' -NumberOfDays 7

        Returns seven days of CPU, memory, network and disk metric data for the connector.

    .EXAMPLE
        PS C:\> Get-CitrixCloudConnectorMetricData -EdgeServerId $id -DataAggregationTime OneHour -Flatten | Export-Csv .\connector-metrics.csv -NoTypeInformation

        Exports hourly metric data for the connector, one row per data point.

    .EXAMPLE
        PS C:\> Get-CitrixCloudConnectorMetricData -EdgeServerId $id -RetrieveProvidersData -Verbose

        Includes provider data and writes verbose logging for the request.

    .INPUTS
        System.String (EdgeServerId, by property name; also accepts the Id and ConnectorId property names)

    .OUTPUTS
        System.Management.Automation.PSCustomObject (Citrix.Cloud.ConnectorMetricData)

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        Connect-CitrixCloud

    .LINK
        https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-connector-healthdata/apis.html#/MetricData/MetricData_FetchMetricDataAsync
#>
    [CmdletBinding(PositionalBinding = $false, HelpUri = 'https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-connector-healthdata/apis.html#/MetricData/MetricData_FetchMetricDataAsync')]
    [OutputType([pscustomobject])]
    param
    (
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [Alias('Id', 'ConnectorId')]
        [ValidateNotNullOrEmpty()]
        [string]$EdgeServerId,
        [Alias('NumOfDays')]
        [ValidateRange(1, 2147483647)]
        [int]$NumberOfDays,
        [ValidateSet('OneHour', 'SixHours', 'OneDay')]
        [string]$DataAggregationTime,
        [switch]$RetrieveProvidersData,
        [switch]$Flatten
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = "MetricData_FetchMetricDataAsync"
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
            $expand = {
                param($Model, $ConnectorId, $Source, $Provider, $Group)
                $common = [ordered]@{
                    EdgeServerId = $ConnectorId
                    Source = $Source
                    Provider = $Provider
                    Group = $Group
                    Identifier = & $getProp $Model 'identifier'
                    Subtype = & $getProp $Model 'subtype'
                    Unit = & $getProp $Model 'unit'
                    Alert = & $getProp $Model 'alert'
                    ChartType = & $getProp $Model 'chartType'
                    MaxValue = & $getProp $Model 'maxValue'
                }
                $points = & $getProp $Model 'data'
                $pointList = @()
                if ($null -ne $points)
                {
                    $pointList = @($points.PSObject.Properties)
                }
                if ($pointList.Count -eq 0)
                {
                    $row = [ordered]@{}
                    foreach ($k in $common.Keys) { $row[$k] = $common[$k] }
                    $row['Key'] = $null
                    $row['Value'] = $null
                    [pscustomobject]$row
                }
                else
                {
                    foreach ($point in $pointList)
                    {
                        $row = [ordered]@{}
                        foreach ($k in $common.Keys) { $row[$k] = $common[$k] }
                        $row['Key'] = $point.Name
                        $row['Value'] = $point.Value
                        [pscustomobject]$row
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
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start process block (EdgeServerId: $EdgeServerId).")
            $headers = Get-CitrixAuthHeader
            $session = Get-CitrixCloudSession
            $query = [System.Collections.Generic.List[string]]::new()
            $query.Add('edgeServerId=' + [System.Uri]::EscapeDataString($EdgeServerId))
            if ($PSBoundParameters.ContainsKey('NumberOfDays'))
            {
                $query.Add('numOfDays=' + $NumberOfDays.ToString([System.Globalization.CultureInfo]::InvariantCulture))
            }
            if ($RetrieveProvidersData)
            {
                $query.Add('retrieveProvidersData=true')
            }
            if ($PSBoundParameters.ContainsKey('DataAggregationTime'))
            {
                $query.Add('dataAggregationTime=' + [System.Uri]::EscapeDataString($DataAggregationTime))
            }
            $uri = '{0}/healthdata/metricdata?{1}' -f $session.BaseUri.TrimEnd('/'), ($query -join '&')
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Request GET $uri (CustomerId: $($session.CustomerId)).")
            $response = Invoke-RestMethod -Uri $uri -Method Get -Headers $headers -ErrorAction Stop
            if ($null -eq $response)
            {
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,The API returned no data for EdgeServerId '$EdgeServerId'.")
            }
            elseif ($Flatten)
            {
                $rows = [System.Collections.Generic.List[object]]::new()
                $sources = [ordered]@{ Cpu = 'cpuData'; Memory = 'memoryData'; Network = 'networkData'; Disk = 'diskData' }
                foreach ($sourceName in $sources.Keys)
                {
                    foreach ($model in @(& $getProp $response $sources[$sourceName]))
                    {
                        foreach ($row in (& $expand $model $EdgeServerId $sourceName $null $null))
                        {
                            $rows.Add($row)
                        }
                    }
                }
                # providersData is a map of provider name -> group name -> list of metrics
                $providersData = & $getProp $response 'providersData'
                if ($null -ne $providersData)
                {
                    foreach ($provider in $providersData.PSObject.Properties)
                    {
                        if ($null -eq $provider.Value) { continue }
                        foreach ($group in $provider.Value.PSObject.Properties)
                        {
                            foreach ($model in @($group.Value))
                            {
                                foreach ($row in (& $expand $model $EdgeServerId 'Provider' $provider.Name $group.Name))
                                {
                                    $rows.Add($row)
                                }
                            }
                        }
                    }
                }
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Flattened $($rows.Count) rows for EdgeServerId '$EdgeServerId'.")
                $PSCmdlet.WriteObject($rows.ToArray(), $true)
            }
            else
            {
                if ($response -is [System.Management.Automation.PSCustomObject])
                {
                    Add-Member -InputObject $response -NotePropertyName 'EdgeServerId' -NotePropertyValue $EdgeServerId -Force
                    $response.PSObject.TypeNames.Insert(0, 'Citrix.Cloud.ConnectorMetricData')
                }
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
