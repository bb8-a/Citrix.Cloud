function Set-CitrixCloudResourceLocation
{
<#
    .SYNOPSIS
        Updates a resource location in Citrix Cloud.

    .DESCRIPTION
        The Set-CitrixCloudResourceLocation cmdlet sends a PUT request to the Citrix Cloud Resource Locations API (Locations_Update)
        to change the name, connectivity (internalOnly) or time zone of a resource location.

        The API uses PUT, so to avoid resetting properties you did not mention, the cmdlet first reads the current resource location
        (Locations_Get) and sends the full name, internalOnly and timeZone values with your changes applied.

        The name cannot contain any of these characters: / \ # ? % | [ ] { } < > $ ^ & +

        Authentication uses the session created by Connect-CitrixCloud (from the Citrix.Cloud.Authentication module). The API host
        (api.cloud.com or api.citrixcloud.jp) and the Citrix-CustomerId header come from that session. Run Connect-CitrixCloud first.

        Compatible with Windows PowerShell 5.1 and PowerShell 7+ (Windows, macOS, Linux).

    .PARAMETER Id
        The ID of the resource location to update. This is the id property returned by Get-CitrixCloudResourceLocation.

    .PARAMETER Name
        The new resource location name. It cannot contain / \ # ? % | [ ] { } < > $ ^ & +

    .PARAMETER InternalOnly
        Sets the resource location connectivity (the internalOnly property). Use -InternalOnly:$false to turn it off.

    .PARAMETER TimeZone
        The new time zone. The API specification only says this is a string, so use the same format that
        Get-CitrixCloudResourceLocation returns for your existing resource locations.

    .PARAMETER PassThru
        Returns the updated resource location instead of nothing.

    .EXAMPLE
        PS C:\> Set-CitrixCloudResourceLocation -Id 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee' -Name 'Toronto DC'

        Renames the resource location.

    .EXAMPLE
        PS C:\> Get-CitrixCloudResourceLocation | Where-Object { $_.name -eq 'Toronto DC' } | Set-CitrixCloudResourceLocation -InternalOnly:$false -PassThru

        Turns off internalOnly for a resource location found by name and returns the result.

    .EXAMPLE
        PS C:\> Set-CitrixCloudResourceLocation -Id $id -TimeZone 'Eastern Standard Time' -WhatIf

        Shows what would be changed without changing it.

    .INPUTS
        System.String (Id, by property name; also accepts the ResourceLocationId property name)

    .OUTPUTS
        None by default.
        System.Management.Automation.PSCustomObject (Citrix.Cloud.ResourceLocation) when -PassThru is used.

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        Get-CitrixCloudResourceLocation

    .LINK
        New-CitrixCloudResourceLocation

    .LINK
        Remove-CitrixCloudResourceLocation

    .LINK
        Connect-CitrixCloud

    .LINK
        https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-resource-locations/overview.html
#>
    [CmdletBinding(PositionalBinding = $false, SupportsShouldProcess, ConfirmImpact = 'Medium', HelpUri = 'https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-resource-locations/overview.html')]
    [OutputType([void], [pscustomobject])]
    param
    (
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [Alias('ResourceLocationId')]
        [ValidateNotNullOrEmpty()]
        [string]$Id,
        [ValidatePattern('^[^\/\\#?%|\[\]{}<>$^&+]+$')]
        [string]$Name,
        [switch]$InternalOnly,
        [ValidateNotNullOrEmpty()]
        [string]$TimeZone,
        [switch]$PassThru
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = "Locations_Update"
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
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start process block (Id: $Id).")
            $changes = @()
            if ($PSBoundParameters.ContainsKey('Name')) { $changes += 'Name' }
            if ($PSBoundParameters.ContainsKey('InternalOnly')) { $changes += 'InternalOnly' }
            if ($PSBoundParameters.ContainsKey('TimeZone')) { $changes += 'TimeZone' }
            if ($changes.Count -eq 0)
            {
                throw [System.ArgumentException]::new('Specify at least one of -Name, -InternalOnly or -TimeZone.')
            }
            $headers = Get-CitrixAuthHeader
            $session = Get-CitrixCloudSession
            $uri = '{0}/resourcelocations/{1}' -f $session.BaseUri.TrimEnd('/'), [System.Uri]::EscapeDataString($Id)
            # PUT replaces the model, so start from the current values (Locations_Get) and apply only the requested changes
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Request GET $uri to read the current values (CustomerId: $($session.CustomerId)).")
            $current = Invoke-RestMethod -Uri $uri -Method Get -Headers $headers -ErrorAction Stop
            $currentName = & $getProp $current 'name'
            $currentInternalOnly = & $getProp $current 'internalOnly'
            $currentTimeZone = & $getProp $current 'timeZone'
            if ($PSBoundParameters.ContainsKey('Name'))
            {
                $newName = $Name
            }
            else
            {
                $newName = $currentName
            }
            if ($PSBoundParameters.ContainsKey('InternalOnly'))
            {
                $newInternalOnly = $InternalOnly.IsPresent
            }
            else
            {
                $newInternalOnly = $currentInternalOnly
            }
            if ($PSBoundParameters.ContainsKey('TimeZone'))
            {
                $newTimeZone = $TimeZone
            }
            else
            {
                $newTimeZone = $currentTimeZone
            }
            $model = [ordered]@{}
            if ($null -ne $newName) { $model['name'] = $newName }
            if ($null -ne $newInternalOnly) { $model['internalOnly'] = [bool]$newInternalOnly }
            if ($null -ne $newTimeZone) { $model['timeZone'] = $newTimeZone }
            $json = ConvertTo-Json -InputObject $model -Depth 5
            if ([string]::IsNullOrEmpty($currentName))
            {
                $label = $Id
            }
            else
            {
                $label = '{0} ({1})' -f $currentName, $Id
            }
            if (-not $PSCmdlet.ShouldProcess("Resource location '$label' in Citrix Cloud customer '$($session.CustomerId)'", "Update resource location ($($changes -join ', '))"))
            {
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Skipped by ShouldProcess (-WhatIf or declined -Confirm) for '$label'.")
                return
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Request PUT $uri (changing: $($changes -join ', ')).")
            # Send the body as UTF-8 bytes so non-ASCII names are not mangled by Windows PowerShell 5.1
            $bodyBytes = [System.Text.Encoding]::UTF8.GetBytes($json)
            $response = Invoke-RestMethod -Uri $uri -Method Put -Headers $headers -Body $bodyBytes -ContentType 'application/json; charset=utf-8' -ErrorAction Stop
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Resource location updated: $label.")
            if ($PassThru)
            {
                if ($response -is [System.Management.Automation.PSCustomObject])
                {
                    $response.PSObject.TypeNames.Insert(0, 'Citrix.Cloud.ResourceLocation')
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
