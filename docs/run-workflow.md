# Run the workflow

Use PowerShell 7 and a Jira API token scoped to `read:jira-work`. Run the following from the repository root.

```powershell
$email = Read-Host 'Jira email'
$token = Read-Host 'Jira API token' -AsSecureString
$jira = @{
    SiteUrl    = 'https://your-site.atlassian.net'
    IssueKey   = 'AZ403-1'
    Credential = [pscredential]::new($email, $token)
}

./Invoke-Azure403Diagnosis.ps1 @jira
```

The default selector reads the ticket's `Already verified:` entry. To interpret free-text notes, build the optional helper on an Apple Intelligence–enabled Mac with Swift command-line tools and the macOS 27 SDK. The model selects supporting sentences on the device. PowerShell checks the quote and chooses between two predefined diagnostics or human review.

```powershell
New-Item -ItemType Directory -Force .build | Out-Null
swiftc triage/ExtractVerifiedFact.swift -o .build/ExtractVerifiedFact
./Invoke-Azure403Diagnosis.ps1 @jira -UseAI
```

For a live query, sign in to Azure CLI with read access to role assignments and group membership. Supply the Azure identifiers independently of the ticket. The engineer makes any permission change.

```powershell
$target = @{
    ContainerScope = '/subscriptions/<id>/resourceGroups/<group>/providers/Microsoft.Storage/storageAccounts/<account>/blobServices/default/containers/<container>'
    GroupObjectId  = '<group-object-id>'
    UserObjectId   = '<user-object-id>'
}

./Invoke-Azure403Diagnosis.ps1 @jira -UseAI -Live @target | ConvertTo-Json -Depth 5
```
