# AZ403-2 Blob read recovery

Both download attempts used Microsoft Entra authentication (`--auth-mode login`). These excerpts show the observations before and after restoring the test user’s group membership.

**Before**

```text
You do not have the required permissions needed to perform this operation.
```

Azure CLI printed the permissions message without a numeric HTTP status.

**After**

The download completed, and printing the downloaded file produced the expected content.

```text
Azure 403 Detective v0.1 test fixture
```
