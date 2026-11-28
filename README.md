# Azure Access Reliability Workflow

A Jira-driven PowerShell workflow that diagnoses denied Azure Blob reads with targeted, read-only permission checks.

## How v0.1 works

PowerShell reads the Jira ticket’s Description through the Jira Cloud REST API. It uses the fact recorded under `Already verified:` to choose one Azure CLI diagnostic or return `NeedsReview` when the evidence is inconclusive. An engineer makes any permission change and retries the download using the same Microsoft Entra test account.

| Jira case | Already verified | Diagnostic selected | Repair |
| --- | --- | --- | --- |
| AZ403-1 | User belonged to the reader group | Check the group’s Storage Blob Data Reader assignment at the container and inherited scopes | Assign the reader role at the container scope |
| AZ403-2 | Reader role was assigned to the group at the container | Check the user’s Entra group membership | Add the user back to the group |

## Live evidence


![PowerShell reading the Jira description for AZ403-1](evidence/jira-incident-input.png)


![Two live runs showing the selected check and its Azure result](evidence/live-diagnostic-output.png)

The output reflects Azure state at query time. See [the AZ403-2 denial and successful retry](evidence/blob-read-recovery.md) for the before-and-after download evidence.

## Run it

Use PowerShell 7, Azure CLI signed in to the target tenant with read access to role assignments and group membership, and a Jira API token scoped to `read:jira-work`. Run from the repository root and replace the example values.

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

To run the selected check and return live evidence, supply the Azure scope and Entra object IDs.

```powershell
$target = @{
    ContainerScope = '/subscriptions/<id>/resourceGroups/<group>/providers/Microsoft.Storage/storageAccounts/<account>/blobServices/default/containers/<container>'
    GroupObjectId  = '<group-object-id>'
    UserObjectId   = '<user-object-id>'
}

./Invoke-Azure403Diagnosis.ps1 @jira -Live @target | ConvertTo-Json -Depth 5
```

## Next phase

Add direct Microsoft Graph queries for identity evidence.
