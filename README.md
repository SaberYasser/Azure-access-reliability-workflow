# Azure Access Reliability Workflow

A user could sign in to Azure but couldn’t download a file from Azure Blob Storage. I worked through two cases in Jira. In each one, the ticket told me what had already been checked and where to look next.

## AZ403-1 · Did the group have permission to read the file?

The user was already in the reader group. I checked the group’s permissions and assigned **Storage Blob Data Reader** on the container where the file was stored.

![Jira ticket showing the failed download and the group membership check](evidence/jira-incident-input.png)

## AZ403-2 · Was the user in the right group?

This time, the group already had permission to read the file. I opened **Microsoft Entra ID** in the Azure portal and checked the group’s **Direct members** list. The screenshot shows the test account listed in the group.

![Azure portal showing the test account in the reader group](evidence/azure-portal-direct-members.png)

After adding the user back to the group, I signed in with that account and downloaded the same file. That was how I confirmed access was restored. [See the failed download and successful retry](evidence/blob-read-recovery.md)

## How automation helps

PowerShell reads the Jira notes and runs the permission check that’s still needed. That gives the next person on the ticket a place to start. An optional AI helper can read notes written in everyday language. [Run the workflow](docs/run-workflow.md)

![PowerShell output showing the Azure check and result for each Jira ticket](evidence/live-diagnostic-output.png)

## What I’d like to try next

I’d like to use **Microsoft Graph** to check who’s in the reader group, **Azure Monitor** to spot failed downloads, and **Azure Logic Apps** to send those alerts to Jira.
