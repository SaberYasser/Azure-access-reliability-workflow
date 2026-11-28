# Azure Access Reliability Workflow

When a user can sign in to Azure but cannot download a blob, the next check depends on what support already knows. This PowerShell workflow reads the Jira handoff, uses optional on-device AI to interpret free-text notes, and runs a targeted permission check so the next engineer can pick up where the last one stopped.

## Support triage SLO

The project’s service-level objective (SLO) is to select the correct next step within 60 seconds of starting triage on at least 90% of tickets. That can mean running a diagnostic or asking an engineer to review inconclusive evidence.

**Rules alone met the objective on 4 of 6 synthetic Jira tickets (67%). With AI, 5 of 6 met it (83%).** The additional ticket described a user found on the group roster in ordinary prose. Across three runs, the workflow selected the storage permission check in 0.78–2.63 seconds, saving the analyst one manual routing decision per six-ticket replay. One actionable ticket still went to review, leaving the 90% target unmet. [Timing and replay method](evidence/triage-slo.md)

## Two Azure incidents, one symptom

### AZ403-1 · Check the storage permission

The ticket confirmed that the user belonged to the reader group. Did that group have permission to read the container? The workflow checked for **Storage Blob Data Reader** at the container and inherited scopes. The repair was to assign the role at the container.

![Jira description identifying the denied download and the fact already checked](evidence/jira-incident-input.png)

### AZ403-2 · Check the user in the Azure portal

This ticket already confirmed the group's storage permission. I opened the group in **Microsoft Entra ID** and checked its **Direct members** tab. The selected row shows the account whose download had failed.

![Azure portal showing 403 Lab Reader as a direct member of Azure403-Blob-Readers](evidence/azure-portal-direct-members.png)

To verify recovery after restoring membership, I signed in as that user and downloaded the same file. [Before-and-after download evidence](evidence/blob-read-recovery.md)

### What PowerShell checked live

Each Jira ticket triggered one read-only Azure CLI query. The timestamps show when PowerShell observed the permissions.

![Live results for the container role assignment and Entra membership checks](evidence/live-diagnostic-output.png)

## Run it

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

## Next phase · Verify group membership with Microsoft Graph

For tickets like AZ403-2, the next version will answer **“Is the user who received the denial listed directly in the group that can read this container?”** It will look up the group's direct members, match the user's Entra ID, and record the result and check time alongside the Jira key. A second engineer can then see what was verified without reopening the portal. [Microsoft Graph group members API](https://learn.microsoft.com/en-us/graph/api/group-list-members?view=graph-rest-1.0)
