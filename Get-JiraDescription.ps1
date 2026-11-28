[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [uri] $SiteUrl,

    [Parameter(Mandatory)]
    [ValidatePattern('^[A-Z][A-Z0-9]+-[1-9][0-9]*$')]
    [string] $IssueKey,

    [Parameter(Mandatory)]
    [pscredential] $Credential
)

$ErrorActionPreference = 'Stop'

function Get-DescriptionText($Node) {
    if ($Node.type -eq 'text') { return $Node.text }
    if ($Node.type -eq 'hardBreak') { return "`n" }
    if (-not $Node.content) { return '' }

    $separator = ''
    if ($Node.type -in 'doc', 'bulletList', 'orderedList', 'listItem', 'blockquote') {
        $separator = "`n"
    }
    return (($Node.content | ForEach-Object { Get-DescriptionText $_ }) -join $separator)
}

$site = $SiteUrl.GetLeftPart([System.UriPartial]::Authority)
$tenant = Invoke-RestMethod -Uri "$site/_edge/tenant_info"
$cloudId = [guid] $tenant.cloudId
$uri = "https://api.atlassian.com/ex/jira/$cloudId/rest/api/3/issue/${IssueKey}?fields=description,created"
$issue = Invoke-RestMethod -Uri $uri -Authentication Basic -Credential $Credential

[pscustomobject] @{
    Key = $issue.key
    Created = $issue.fields.created
    Description = Get-DescriptionText $issue.fields.description
}
