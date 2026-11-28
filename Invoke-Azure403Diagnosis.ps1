[CmdletBinding(DefaultParameterSetName = 'Plan')]
param(
    [Parameter(Mandatory)]
    [uri] $SiteUrl,

    [Parameter(Mandatory)]
    [string] $IssueKey,

    [Parameter(Mandatory)]
    [pscredential] $Credential,

    [Parameter(Mandatory, ParameterSetName = 'Live')]
    [switch] $Live,

    [Parameter(Mandatory, ParameterSetName = 'Live')]
    [ValidateNotNullOrEmpty()]
    [string] $ContainerScope,

    [Parameter(Mandatory, ParameterSetName = 'Live')]
    [guid] $GroupObjectId,

    [Parameter(Mandatory, ParameterSetName = 'Live')]
    [guid] $UserObjectId
)

$ErrorActionPreference = 'Stop'
$issue = & (Join-Path $PSScriptRoot 'Get-JiraDescription.ps1') -SiteUrl $SiteUrl -IssueKey $IssueKey -Credential $Credential

$result = [ordered] @{
    Ticket = $issue.Key
    NextCheck = 'NeedsReview'
    Reason = 'The description does not identify exactly one of the expected verified facts.'
    Mode = 'Plan'
    Evidence = $null
}

# Only evidence explicitly marked as verified drives this rule-based baseline.
$evidence = [regex]::Matches($issue.Description, '(?im)(?:^|(?<=\.))[ \t]*Already verified:[ \t]*(?<fact>[\s\S]*?)(?=^[ \t]*(?:Already verified|Scope):|\z)')
$fact = ''
if ($evidence.Count -eq 1) {
    $fact = $evidence[0].Groups['fact'].Value
}

$membershipVerified = $fact -match '\b(?:is|was)\s+(?:a\s+)?member\s+of\b'
$roleVerified = $fact -match '\bhas\s+the\s+Storage\s+Blob\s+Data\s+Reader\s+role\s+assigned\b'

if ($membershipVerified -xor $roleVerified) {
    if ($membershipVerified) {
        $result.NextCheck = 'ContainerRoleAssignment'
        $result.Reason = 'The ticket already verifies group membership.'
    }
    else {
        $result.NextCheck = 'EntraGroupMembership'
        $result.Reason = 'The ticket already verifies the container role assignment.'
    }
}

if (-not $Live -or $result.NextCheck -eq 'NeedsReview') {
    return [pscustomobject] $result
}

# Use operator-supplied Azure identifiers, never commands or targets from Jira.
$scopePattern = '^/subscriptions/(?<subscription>[0-9a-f-]{36})/resourceGroups/[^/]+/providers/Microsoft\.Storage/storageAccounts/[a-z0-9]{3,24}/blobServices/default/containers/[a-z0-9-]+$'
if ($ContainerScope -notmatch $scopePattern) {
    throw 'ContainerScope must be the Azure resource ID of a named blob container.'
}
$subscriptionId = [guid] $Matches.subscription
$result.Mode = 'Live'
$result.CheckedAtUtc = [datetime]::UtcNow.ToString('o')

if ($result.NextCheck -eq 'ContainerRoleAssignment') {
    $output = az role assignment list --subscription $subscriptionId --scope $ContainerScope `
        --assignee-object-id $GroupObjectId --fill-principal-name false --include-inherited `
        --role 'Storage Blob Data Reader' --query '[].{Scope:scope,Condition:condition}' -o json --only-show-errors
    if ($LASTEXITCODE -ne 0) { throw 'Azure CLI could not read the container role assignments.' }

    $assignments = $output | ConvertFrom-Json -NoEnumerate
    if ($assignments -isnot [array]) { throw 'Azure CLI did not return a role assignment list.' }
    $result.Evidence = @{
        MatchingAssignments = $assignments.Count
        Assignments = $assignments
    }
}
else {
    $output = az ad group member check --group $GroupObjectId `
        --member-id $UserObjectId --query value -o json --only-show-errors
    if ($LASTEXITCODE -ne 0) { throw 'Azure CLI could not read Entra group membership.' }

    $isMember = $output | ConvertFrom-Json
    if ($isMember -isnot [bool]) { throw 'Azure CLI did not return a membership result.' }
    $result.Evidence = @{ IsMember = $isMember }
}

[pscustomobject] $result
