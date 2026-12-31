# FoundDesk — Campus Lost & Found (v2.0.0)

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

## Acceptance checks
Reset if using a previous browser session. Six items, four unclaimed, two returned. Filter Stationery + search Library: F101 only. Register "Blue water bottle", Library, Accessories, 2026-12-28: F107; counts become 7/5/2. Refresh preserves records. Mark F107 returned: 7/4/3; undo: 7/5/2. Blank fields or invalid calendar dates are rejected.

V2 release is 2.0.0. The review as-of date defaults to 2026-12-28 and persists across refresh. At that date, the independent Review due count is 2 (F101 at 10 days, F102 at 8 days). Review due only + Stationery + Library shows only F101 and does not change the dashboard count. Setting the review date to 2026-12-27 keeps two due items; setting it to 2026-12-26 leaves only F101 due. An unclaimed future-dated item is excluded from due totals and shows a future-date message. Registering an unclaimed item found 2026-12-21 raises the due count to 3; marking it returned lowers it to 2; undoing the return restores 3. Reset restores the default date, clears filters, and returns to six seed items/two due. Automated tests run with `node --test tests/items.test.js`. The health JSON indicates static reachability, not a backend health check.

## GitHub Actions and Azure deployment
The repository-root `.github/workflows/ci.yml` runs the item tests, Terraform formatting and validation checks, then creates a SHA-stamped ZIP containing only `site/` and publishes it as a GitHub Actions artifact. Pull requests run CI and package checks only; they do not receive an Azure token, access remote Terraform state, or deploy. A successful push to `main` proceeds to the protected Azure deployment job. A manual run on `main` runs CI and deploys the current commit; it has no rollback input.

Before enabling the Azure job, configure the GitHub **`azure-production` environment** with required reviewers and restrict it to the protected `main` branch. Configure an Entra federated credential for this environment's GitHub OIDC subject (`repo:<owner>/<repository>:environment:azure-production`), audience `api://AzureADTokenExchange`. The OIDC service principal needs `Virtual Machine Contributor` on the existing VM and `Storage Blob Data Contributor` on the release container or storage account. The VM's attached user-assigned managed identity needs `Storage Blob Data Reader` on the private release container. Do not add a client secret, storage key, SAS token, or private SSH key.

Add these values as GitHub **environment variables** for `azure-production`:

| Variable | Purpose |
| --- | --- |
| `AZURE_CLIENT_ID` | OIDC application/service-principal client ID |
| `AZURE_TENANT_ID` | Entra tenant ID |
| `AZURE_SUBSCRIPTION_ID` | Approved Azure subscription ID |
| `AZURE_RESOURCE_GROUP` | Existing resource group used by the FoundDesk VM |
| `AZURE_VM_NAME` | Existing FoundDesk VM name |
| `RELEASE_STORAGE_ACCOUNT` | Storage account holding the private release container |
| `RELEASE_CONTAINER` | Existing private release container (for example, `founddesk-releases`) |

The deployment uses only the existing Azure resources; it does not initialize Terraform, access remote state, create a storage container, or provision infrastructure. CI still checks Terraform formatting and configuration validity. The deployment reads the attached user-assigned identity's client ID from the VM resource (covered by VM read access) and uses it to obtain a token from IMDS. No client secret, storage key, SAS token, or extra GitHub secret is used.

The workflow stores immutable packages under `releases/<commit-sha>/`, then uses Azure VM Run Command to have the VM's managed identity download and checksum-verify the release, set static files and directories readable/traversable by Nginx, atomically activate the release, and verify the live health and version endpoints. If the smoke test fails, the VM attempts to restore its previous release and the workflow fails. The pre-created release container must exist before running deployment.

The Azure OIDC identity does not need resource-group read or Terraform provisioning permissions for this deployment-only workflow. GitHub workflow artifacts are retained for 30 days. On a failed deployment smoke test, the VM deploy script attempts to restore the immediately previous active release.

The site stores records in each browser's local storage, so Azure deployment publishes the static demo, not a shared production lost-and-found register. The existing Terraform configuration and VM must match the GitHub environment values before the first deployment. The workflow does not create or alter Entra identities or role assignments. V2 review-due filter and aging summary are described in the assignment.

## Terraform backend setup
The Azure state Storage Account and private `tfstate` container must exist before Terraform can initialize its remote backend. Bootstrap them once with local state, then initialize the main configuration with the checked-in backend settings. From a terminal with Azure CLI signed in to the intended subscription:

```sh
cd infra
bash apply.sh
```

The root `infra/terraform.tfvars` supplies the FoundDesk input values, and `backend.tfbackend` supplies the remote state account, container, key, and subscription. The script runs Terraform with input prompts disabled and apply approval automatic, so it does not ask for variables, backend settings, or confirmation. The state account and private container must already exist, and the signed-in identity needs the Storage Blob Data Contributor role on the state account plus permission to create FoundDesk resources. Azure tenant MFA policy must also be satisfied; Terraform cannot bypass missing authorization or MFA.
