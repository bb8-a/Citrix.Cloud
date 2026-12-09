function New-CitrixCloudResourceLocation
{
<#
    .SYNOPSIS
        Creates a resource location in Citrix Cloud.

    .DESCRIPTION
        The New-CitrixCloudResourceLocation cmdlet sends a POST request to the Citrix Cloud Resource Locations API (Locations_Create)
        and creates a resource location for the customer. It returns the new resource location, including the id that the other
        resource location cmdlets use.

        The name cannot contain any of these characters: / \ # ? % | [ ] { } < > $ ^ & +

        Authentication uses the session created by Connect-CitrixCloud (from the Citrix.Cloud.Authentication module). The API host
        (api.cloud.com or api.citrixcloud.jp) and the Citrix-CustomerId header come from that session. Run Connect-CitrixCloud first.

        Compatible with Windows PowerShell 5.1 and PowerShell 7+ (Windows, macOS, Linux).

    .PARAMETER Name
        The resource location name. It cannot contain / \ # ? % | [ ] { } < > $ ^ & +

    .PARAMETER InternalOnly
        Sets the resource location connectivity (the internalOnly property). If omitted, the service default is used.

    .PARAMETER TimeZone
        The time zone for the resource location. The API specification only says this is a string, so use the same format that
        Get-CitrixCloudResourceLocation returns for your existing resource locations. If omitted, the service default is used.

    .EXAMPLE
        PS C:\> New-CitrixCloudResourceLocation -Name 'Toronto Datacenter'

        Creates a resource location named Toronto Datacenter.

    .EXAMPLE
        PS C:\> New-CitrixCloudResourceLocation -Name 'Toronto Datacenter' -TimeZone 'Eastern Standard Time' -WhatIf

        Shows what would be created without creating it.

    .INPUTS
        System.String (Name, by property name)

    .OUTPUTS
        System.Management.Automation.PSCustomObject (Citrix.Cloud.ResourceLocation)

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        Get-CitrixCloudResourceLocation

    .LINK
        Set-CitrixCloudResourceLocation

    .LINK
        Remove-CitrixCloudResourceLocation

    .LINK
        Connect-CitrixCloud

    .LINK
        https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-resource-locations/overview.html
#>
    [CmdletBinding(PositionalBinding = $false, SupportsShouldProcess, ConfirmImpact = 'Medium', HelpUri = 'https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-resource-locations/overview.html')]
    [OutputType([pscustomobject])]
    param
    (
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [ValidatePattern('^[^\/\\#?%|\[\]{}<>$^&+]+$')]
        [string]$Name,
        [switch]$InternalOnly,
        [ValidateNotNullOrEmpty()]
        [string]$TimeZone
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = "Locations_Create"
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
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start process block (Name: $Name).")
            $headers = Get-CitrixAuthHeader
            $session = Get-CitrixCloudSession
            $uri = '{0}/resourcelocations/' -f $session.BaseUri.TrimEnd('/')
            # Only send the properties that were supplied
            $model = [ordered]@{ name = $Name }
            if ($PSBoundParameters.ContainsKey('InternalOnly'))
            {
                $model['internalOnly'] = $InternalOnly.IsPresent
            }
            if ($PSBoundParameters.ContainsKey('TimeZone'))
            {
                $model['timeZone'] = $TimeZone
            }
            $json = ConvertTo-Json -InputObject $model -Depth 5
            if (-not $PSCmdlet.ShouldProcess("Citrix Cloud customer '$($session.CustomerId)'", "Create resource location '$Name'"))
            {
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Skipped by ShouldProcess (-WhatIf or declined -Confirm).")
                return
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Request POST $uri (CustomerId: $($session.CustomerId)).")
            # Send the body as UTF-8 bytes so non-ASCII names are not mangled by Windows PowerShell 5.1
            $bodyBytes = [System.Text.Encoding]::UTF8.GetBytes($json)
            $response = Invoke-RestMethod -Uri $uri -Method Post -Headers $headers -Body $bodyBytes -ContentType 'application/json; charset=utf-8' -ErrorAction Stop
            if ($response -is [System.Management.Automation.PSCustomObject])
            {
                $response.PSObject.TypeNames.Insert(0, 'Citrix.Cloud.ResourceLocation')
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Resource location created: $Name.")
            $PSCmdlet.WriteObject($response)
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
