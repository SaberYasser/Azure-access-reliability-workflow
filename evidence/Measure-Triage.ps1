[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$cases = @(
    @{
        Ticket = 'EVAL-1'; Expected = 'ContainerRoleAssignment'
        Description = "The user received an access denial reading a private test blob with an Entra login.`nAlready verified: The user was a member of the intended Entra security group."
    }
    @{
        Ticket = 'EVAL-2'; Expected = 'EntraGroupMembership'
        Description = "An Entra-authenticated blob download was denied.`nAlready verified: The group has the Storage Blob Data Reader role assigned directly to the affected container."
    }
    @{
        Ticket = 'EVAL-3'; Expected = 'ContainerRoleAssignment'
        Description = 'A private blob read using Entra authentication was denied. The on-call engineer checked the group roster and found the affected user listed in the intended reader group. The ticket contains no Azure IAM findings.'
    }
    @{
        Ticket = 'EVAL-4'; Expected = 'EntraGroupMembership'
        Description = 'The user could authenticate but could not open a blob. An engineer confirmed in IAM that the intended Entra group was granted Storage Blob Data Reader at the affected container. The group roster has yet to be reviewed.'
    }
    @{
        Ticket = 'EVAL-5'; Expected = 'NeedsReview'
        Description = 'An Entra-authenticated blob read failed. The reporter thinks the user is probably in the reader group and says the container role should be in place. Neither item has been checked.'
    }
    @{
        Ticket = 'EVAL-6'; Expected = 'NeedsReview'
        Description = "The blob read still fails under Entra authentication.`nAlready verified: The user was a member of the intended group, and the group has the Storage Blob Data Reader role assigned directly to the affected container."
    }
)

# Replay only the two HTTP reads made by Get-JiraDescription. The selector and model run normally.
function Invoke-RestMethod {
    param([uri] $Uri, $Authentication, $Credential)

    if ($Uri.AbsoluteUri -eq 'https://fixture.invalid/_edge/tenant_info') {
        return @{ cloudId = [guid]::Empty }
    }
    if ($Uri.Host -ne 'api.atlassian.com' -or $Uri.Segments[-1] -ne $case.Ticket) {
        throw "Unexpected fixture request: $Uri"
    }
    $paragraphs = foreach ($line in ($case.Description -split "`n")) {
        @{ type = 'paragraph'; content = @(@{ type = 'text'; text = $line }) }
    }
    return @{ key = $case.Ticket; fields = @{
        created = $fixtureCreated
        description = @{ type = 'doc'; content = @($paragraphs) }
    } }
}

$workflow = Join-Path $PSScriptRoot '../Invoke-Azure403Diagnosis.ps1'
foreach ($case in $cases) {
    foreach ($useAI in $false, $true) {
        $fixtureCreated = [datetimeoffset]::UtcNow
        $timer = [System.Diagnostics.Stopwatch]::StartNew()
        try {
            $run = & $workflow -SiteUrl 'https://fixture.invalid' -IssueKey $case.Ticket `
                -Credential ([pscredential]::Empty) -UseAI:$useAI
            $seconds = $run.TriageSeconds
            $actual = $run.NextCheck
            $source = $run.DecisionSource
        }
        catch {
            $seconds = $timer.Elapsed.TotalSeconds
            $actual = 'Error'
            $source = 'Error'
            Write-Warning "$($case.Ticket) failed: $($_.Exception.Message)"
        }
        [pscustomobject] @{
            Ticket = $case.Ticket
            Mode = if ($useAI) { 'Rules + AI' } else { 'Rules' }
            Expected = $case.Expected
            Actual = $actual
            DecisionSource = $source
            Seconds = [math]::Round($seconds, 3)
            MetObjective = $actual -eq $case.Expected -and $source -ne 'AIUnavailable' -and $seconds -le 60
        }
    }
}
