# FoundDesk — Campus Lost & Found (v1.0.0)

Static HTML, CSS and JavaScript demo. No database, npm install or Docker required. Browser-local storage is not a shared production lost-and-found register. Use fictional item descriptions only. Python 3 and Node.js 20+ recommended.

## Run locally
Open CMD or PowerShell in the extracted application folder.
```bat
py -m http.server 8000 --bind 127.0.0.1 --directory site
```
If py is unavailable use python; Linux/macOS use python3. Open http://localhost:8000/. Ctrl+C stops the server. Do not open index.html via file:// because version JSON uses HTTP.
From another terminal:
```bat
node --test tests/items.test.js
curl.exe -f http://localhost:8000/health.json
curl.exe -f http://localhost:8000/version.json
```
Linux/macOS use curl.

## Initial acceptance
Reset if using a previous browser session. Six items, four unclaimed, two returned; version 1.0.0. Filter Stationery + search Library: F101 only. Clear filters. Register "Blue water bottle", Library, Accessories, 2026-12-28: F107, counts 7/5/2. Refresh preserves record. Mark F107 returned: 7/4/3; undo: 7/5/2. Reset: 6/4/2. Blank fields or invalid calendar date rejected. Six Node tests pass. The health JSON indicates static reachability, not a backend health check.

## GitHub Actions and Azure deployment
The repository-root `.github/workflows/ci.yml` runs the item tests, Terraform formatting and validation checks, then creates a SHA-stamped ZIP containing only `site/` and publishes it as a GitHub Actions artifact. Pull requests run CI and package checks only; they do not receive an Azure token, access remote Terraform state, or deploy. A successful push to `main` proceeds to the protected Azure deployment job. A manual run on `main` can redeploy a retained release by supplying its full commit SHA as `rollback_sha`; leave it blank to deploy the current run's package.

Before enabling the Azure job, configure the GitHub **`azure-production` environment** with required reviewers and restrict it to the protected `main` branch. Configure an Entra federated credential for this environment's GitHub OIDC subject (`repo:<owner>/<repository>:environment:azure-production`), audience `api://AzureADTokenExchange`. The approved service principal needs only the trainer-approved permissions to manage the FoundDesk resources and upload the release ZIP/checksum. The VM's existing user-assigned managed identity needs read access to the private release container. Do not add a client secret, storage key, SAS token, or private SSH key.

Add these values as GitHub **environment variables** for `azure-production`:

| Variable | Purpose |
| --- | --- |
| `AZURE_CLIENT_ID` | OIDC application/service-principal client ID |
| `AZURE_TENANT_ID` | Entra tenant ID |
| `AZURE_SUBSCRIPTION_ID` | Approved Azure subscription ID |
| `AZURE_RESOURCE_GROUP` | Existing resource group used by the FoundDesk VM |
| `AZURE_VM_NAME` | Terraform-managed FoundDesk VM name |
| `RELEASE_STORAGE_ACCOUNT` | Storage account holding the private release container |
| `RELEASE_CONTAINER` | Private release container; Terraform creates `founddesk-releases` |
| `TF_STATE_RESOURCE_GROUP` | Resource group containing the pre-provisioned Terraform state account |
| `TF_STATE_STORAGE_ACCOUNT` | Pre-provisioned remote-state storage account |
| `TF_STATE_CONTAINER` | Team-specific private state container |
| `TF_STATE_KEY` | Stable team-specific state blob name |

No additional GitHub variables or secrets are required by the deployment job. Its remaining Terraform inputs (including the approved SSH CIDR, public SSH key, and VM managed-identity resource ID) come from the checked-in `infra/terraform.tfvars`; the VM identity ID is exposed as a Terraform output for the deployment script. Review that file and keep its SSH key public-only. The workflow initializes the configured AzureRM backend using Entra/OIDC, saves a plan and applies that exact plan in the protected job. The saved plan and state are not uploaded as workflow artifacts. The deploy step stores immutable packages under `releases/<commit-sha>/`, then uses Azure VM Run Command to have the VM's managed identity download and checksum-verify the release, atomically activate it in Nginx, and verify the live health and version endpoints. If the smoke test fails, the VM attempts to restore its previous release and the workflow fails.

The Azure OIDC identity must be authorized for the resource group, the artifact container, and the remote-state container at the scopes required by the trainer. The state container and key must be dedicated to this team. A retained release is available for rollback only while its package remains in the private Azure Blob container; GitHub workflow artifacts are retained for 30 days.

The site stores records in each browser's local storage, so Azure deployment publishes the static demo, not a shared production lost-and-found register. The existing Terraform configuration and VM must match the GitHub environment values before the first deployment. The workflow does not create or alter Entra identities or role assignments. V2 review-due filter and aging summary are described in the assignment.

## Terraform backend setup
The Azure state Storage Account and private `tfstate` container must exist before Terraform can initialize its remote backend. Bootstrap them once with local state, then initialize the main configuration with the checked-in backend settings. From a terminal with Azure CLI signed in to the intended subscription:

```sh
cd infra
bash apply.sh
```

The root `infra/terraform.tfvars` supplies the FoundDesk input values, and `backend.tfbackend` supplies the remote state account, container, key, and subscription. The script runs Terraform with input prompts disabled and apply approval automatic, so it does not ask for variables, backend settings, or confirmation. The state account and private container must already exist, and the signed-in identity needs the Storage Blob Data Contributor role on the state account plus permission to create FoundDesk resources. Azure tenant MFA policy must also be satisfied; Terraform cannot bypass missing authorization or MFA.
