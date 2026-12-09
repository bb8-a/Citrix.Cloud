function Set-CitrixCloudAdministratorAccess
{
<#
    .SYNOPSIS
        Changes the access type and policies of a Citrix Cloud administrator.

    .DESCRIPTION
        The Set-CitrixCloudAdministratorAccess cmdlet sends a PUT request to the Citrix Cloud Administrators API (UpdateAdministratorAccess) and
        replaces the roles and permissions of an existing administrator.

        The access you send replaces the existing access. For a Custom administrator, send the full list of policies you want them to have, not only the
        changes. Read the current access first with Get-CitrixCloudAdministratorAccess and edit that list.

        This changes who can do what in your Citrix Cloud account. The cmdlet asks for confirmation by default; use -WhatIf to preview it.

        Authentication uses the session created by Connect-CitrixCloud (from the Citrix.Cloud.Authentication module). Run Connect-CitrixCloud first.

        Compatible with Windows PowerShell 5.1 and PowerShell 7+ (Windows, macOS, Linux).

    .PARAMETER Id
        The Citrix Cloud administrator ID, up to 100 characters.

    .PARAMETER AccessType
        Full, Custom or Reinvite.

    .PARAMETER Policies
        A list of access policies for a Custom administrator. Each policy is an object or hashtable with these properties:
          name         Policy name, 1 to 36 letters, digits, underscore or hyphen (for example notifications).
          serviceName  Service name with the same rules (for example Platform).
          checkable    A hashtable with value (true or false) and canChangeValue (true or false). Optional in the API, but normally supplied.
          scopeChoices Optional hashtable: allScopesSelected, and choices (name and checkable for each scope).
          displayName  Optional display name, up to 256 characters.
        Use the policies returned by Get-CitrixCloudAdministratorAccess as a template.

    .PARAMETER DisplayName
        Shown in the confirmation prompt. Not sent to the API. It is filled in when you pipe from Get-CitrixCloudAdministrator.

    .PARAMETER PassThru
        Reads the access again after the update and returns it.

    .EXAMPLE
        PS C:\> Set-CitrixCloudAdministratorAccess -Id $id -AccessType Full -WhatIf

        Shows what would change, without sending the request.

    .EXAMPLE
        PS C:\> $access = Get-CitrixCloudAdministratorAccess -Id $id
        $access.policies = @($access.policies | Where-Object { $_.serviceName -ne 'Platform' })
        Set-CitrixCloudAdministratorAccess -Id $id -AccessType Custom -Policies $access.policies

        Removes the Platform policies from a custom administrator and keeps the rest.

    .INPUTS
        System.String (Id, by property name; also accepts userId)

    .OUTPUTS
        None, or System.Management.Automation.PSCustomObject (Citrix.Cloud.AdministratorAccess) with -PassThru

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        Get-CitrixCloudAdministratorAccess

    .LINK
        New-CitrixCloudAdministrator

    .LINK
        Remove-CitrixCloudAdministrator

    .LINK
        Connect-CitrixCloud

    .LINK
        https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-administrators/overview.html
#>
    [CmdletBinding(PositionalBinding = $false, SupportsShouldProcess, ConfirmImpact = 'High', HelpUri = 'https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-administrators/overview.html')]
    [OutputType([void], [pscustomobject])]
    param
    (
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [Alias('UserId')]
        [ValidateNotNullOrEmpty()]
        [ValidateLength(1, 100)]
        [string]$Id,
        [Parameter(Mandatory)]
        [ValidateSet('Full', 'Custom', 'Reinvite')]
        [string]$AccessType,
        [object[]]$Policies,
        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$DisplayName,
        [switch]$PassThru
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = "UpdateAdministratorAccess"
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
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start process block (Id: $Id, AccessType: $AccessType).")
            foreach ($policy in @($Policies))
            {
                if ($null -eq $policy)
                {
                    continue
                }
                $policyName = & $getProp $policy 'name'
                $policyService = & $getProp $policy 'serviceName'
                if ($policy -is [System.Collections.IDictionary])
                {
                    $policyName = $policy['name']
                    $policyService = $policy['serviceName']
                }
                if ([string]::IsNullOrWhiteSpace($policyName) -or [string]::IsNullOrWhiteSpace($policyService))
                {
                    throw 'Every policy needs a name and a serviceName.'
                }
            }
            if ($AccessType -eq 'Custom' -and @($Policies).Count -eq 0)
            {
                $PSCmdlet.WriteWarning('AccessType is Custom but no -Policies were given, so the administrator may lose all access.')
            }
            $headers = Get-CitrixAuthHeader
            $session = Get-CitrixCloudSession
            $uri = '{0}/administrators/access?id={1}' -f $session.BaseUri.TrimEnd('/'), [System.Uri]::EscapeDataString($Id)
            $body = [ordered]@{ accessType = $AccessType }
            if ($PSBoundParameters.ContainsKey('Policies'))
            {
                $body['policies'] = @($Policies)
            }
            $json = ConvertTo-Json -InputObject $body -Depth 10
            $label = $DisplayName
            if (-not $label) { $label = $Id }
            if (-not $PSCmdlet.ShouldProcess("Administrator '$label' in Citrix Cloud customer '$($session.CustomerId)'", "Set access to $AccessType"))
            {
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Skipped by ShouldProcess (-WhatIf or declined -Confirm).")
                return
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Request PUT $uri (CustomerId: $($session.CustomerId)).")
            $bodyBytes = [System.Text.Encoding]::UTF8.GetBytes($json)
            $null = Invoke-RestMethod -Uri $uri -Method Put -Headers $headers -Body $bodyBytes -ContentType 'application/json; charset=utf-8' -ErrorAction Stop
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Access updated for administrator '$label'.")
            if ($PassThru)
            {
                $current = Get-CitrixCloudAdministratorAccess -Id $Id -Verbose:$false
                $PSCmdlet.WriteObject($current)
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
