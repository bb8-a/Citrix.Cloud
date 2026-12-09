function New-CitrixCloudAdministrator
{
<#
    .SYNOPSIS
        Creates a Citrix Cloud administrator or invites one.

    .DESCRIPTION
        The New-CitrixCloudAdministrator cmdlet sends a POST request to the Citrix Cloud Administrators API (CreateAdministrator) and creates an
        administrator for the customer. Use it to invite a user by email, to add a user or group from an external identity provider such as Azure
        AD or Active Directory, or to add an administrator with a custom set of policies.

        This grants access to your Citrix Cloud account. Use -WhatIf first, and give the least access that works: Custom with only the policies
        that are needed, instead of Full.

        Typical combinations:
          Invite a Citrix user by email   -ProviderType CitrixSts -Type AdministratorUser -Email <address> -AccessType Full
          Add an Azure AD user or group   -ProviderType AzureAd -Type AdministratorUser (or AdministratorGroup) -ExternalProviderId <tenant> -ExternalUserId <object ID> -AccessType Custom -Policies <list>

        The names (display name, first name, last name) cannot contain the characters < > : / or \.

        Authentication uses the session created by Connect-CitrixCloud (from the Citrix.Cloud.Authentication module). Run Connect-CitrixCloud first.

        Compatible with Windows PowerShell 5.1 and PowerShell 7+ (Windows, macOS, Linux).

    .PARAMETER AccessType
        Full, Custom or Reinvite. Custom uses the policies in -Policies. Reinvite sends a new invitation.

    .PARAMETER ProviderType
        The identity provider: Ad, AzureAd, CitrixSts or Google.

    .PARAMETER Type
        The administrator type, for example AdministratorUser, AdministratorGroup or ServicePrincipal.

    .PARAMETER Email
        The email address of the user to invite.

    .PARAMETER DisplayName
        The display name, up to 256 characters.

    .PARAMETER FirstName
        The first name, up to 256 characters.

    .PARAMETER LastName
        The last name, up to 256 characters.

    .PARAMETER ExternalProviderId
        The ID of the external identity provider, for example the Azure AD tenant ID.

    .PARAMETER ExternalUserId
        The ID of the user or group in the external identity provider, for example the Azure AD object ID.

    .PARAMETER Policies
        A list of access policies for a Custom administrator. Each policy is an object or hashtable with these properties:
          name         Policy name, 1 to 36 letters, digits, underscore or hyphen (for example notifications).
          serviceName  Service name with the same rules (for example Platform).
          checkable    A hashtable with value (true or false) and canChangeValue (true or false). Optional in the API, but normally supplied.
          scopeChoices Optional hashtable: allScopesSelected, and choices (name and checkable for each scope).
          displayName  Optional display name, up to 256 characters.
        Use the policies returned by Get-CitrixCloudAdministratorAccess as a template.

    .EXAMPLE
        PS C:\> New-CitrixCloudAdministrator -ProviderType CitrixSts -Type AdministratorUser -Email 'jenny.rosen@example.com' -FirstName Jenny -LastName Rosen -AccessType Full -WhatIf

        Shows what would be created, without sending the request.

    .EXAMPLE
        PS C:\> New-CitrixCloudAdministrator -ProviderType AzureAd -Type AdministratorGroup -DisplayName 'Citrix Admins' -ExternalProviderId $tenantId -ExternalUserId $groupId -AccessType Custom -Policies $policies

        Adds an Azure AD group with a custom set of policies.

    .INPUTS
        None

    .OUTPUTS
        System.Management.Automation.PSCustomObject (Citrix.Cloud.Administrator)

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        Get-CitrixCloudAdministrator

    .LINK
        Set-CitrixCloudAdministratorAccess

    .LINK
        Remove-CitrixCloudAdministrator

    .LINK
        Connect-CitrixCloud

    .LINK
        https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-administrators/overview.html
#>
    [CmdletBinding(PositionalBinding = $false, SupportsShouldProcess, ConfirmImpact = 'Medium', HelpUri = 'https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-administrators/overview.html')]
    [OutputType([pscustomobject])]
    param
    (
        [Parameter(Mandatory)]
        [ValidateSet('Full', 'Custom', 'Reinvite')]
        [string]$AccessType,
        [Parameter(Mandatory)]
        [ValidateSet('Ad', 'AzureAd', 'CitrixSts', 'Google')]
        [string]$ProviderType,
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [ArgumentCompleter({ param($commandName, $parameterName, $wordToComplete) 'AdministratorUser', 'AdministratorGroup', 'ServicePrincipal' | Where-Object { $_ -like "$wordToComplete*" } })]
        [string]$Type,
        [ValidateNotNullOrEmpty()]
        [ValidatePattern('^[^@\s]+@[^@\s]+$')]
        [string]$Email,
        [ValidateLength(0, 256)]
        [ValidatePattern('^[^<>:/\\]*$')]
        [string]$DisplayName,
        [ValidateLength(0, 256)]
        [ValidatePattern('^[^<>:/\\]*$')]
        [string]$FirstName,
        [ValidateLength(0, 256)]
        [ValidatePattern('^[^<>:/\\]*$')]
        [string]$LastName,
        [ValidateNotNullOrEmpty()]
        [ValidateLength(1, 8192)]
        [string]$ExternalProviderId,
        [ValidateNotNullOrEmpty()]
        [ValidateLength(1, 8192)]
        [string]$ExternalUserId,
        [object[]]$Policies
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = "CreateAdministrator"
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
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start process block (AccessType: $AccessType, ProviderType: $ProviderType, Type: $Type).")
            # Check the policies before anything is sent, so the error names the problem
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
                $PSCmdlet.WriteWarning('AccessType is Custom but no -Policies were given, so the administrator may have no access.')
            }
            $headers = Get-CitrixAuthHeader
            $session = Get-CitrixCloudSession
            $uri = '{0}/administrators/$create' -f $session.BaseUri.TrimEnd('/')
            $body = [ordered]@{
                accessType = $AccessType
                providerType = $ProviderType
                type = $Type
            }
            if ($PSBoundParameters.ContainsKey('Email')) { $body['email'] = $Email }
            if ($PSBoundParameters.ContainsKey('DisplayName')) { $body['displayName'] = $DisplayName }
            if ($PSBoundParameters.ContainsKey('FirstName')) { $body['firstName'] = $FirstName }
            if ($PSBoundParameters.ContainsKey('LastName')) { $body['lastName'] = $LastName }
            if ($PSBoundParameters.ContainsKey('ExternalProviderId')) { $body['externalProviderId'] = $ExternalProviderId }
            if ($PSBoundParameters.ContainsKey('ExternalUserId')) { $body['externalUserId'] = $ExternalUserId }
            if ($PSBoundParameters.ContainsKey('Policies')) { $body['policies'] = @($Policies) }
            $json = ConvertTo-Json -InputObject $body -Depth 10
            $label = $DisplayName
            if (-not $label) { $label = $Email }
            if (-not $label) { $label = $ExternalUserId }
            if (-not $PSCmdlet.ShouldProcess("Citrix Cloud customer '$($session.CustomerId)' at '$uri'", "Create $Type '$label' with $AccessType access"))
            {
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Skipped by ShouldProcess (-WhatIf or declined -Confirm).")
                return
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Request POST $uri (CustomerId: $($session.CustomerId)).")
            # Send the body as UTF-8 bytes so non-ASCII names are not mangled by Windows PowerShell 5.1
            $bodyBytes = [System.Text.Encoding]::UTF8.GetBytes($json)
            $response = Invoke-RestMethod -Uri $uri -Method Post -Headers $headers -Body $bodyBytes -ContentType 'application/json; charset=utf-8' -ErrorAction Stop
            if ($null -ne $response)
            {
                $response.PSObject.TypeNames.Insert(0, 'Citrix.Cloud.Administrator')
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
