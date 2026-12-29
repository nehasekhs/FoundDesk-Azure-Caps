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

## GitHub Actions and deployment
The repository-root `.github/workflows/ci.yml` runs the item tests, Terraform formatting and validation checks, then creates a SHA-stamped ZIP containing only `site/` and publishes it as a GitHub Actions artifact. The workflow runs on pushes and pull requests to `main`, and can also be started manually from the Actions tab. Azure VM deployment is not configured in this workflow; deployment credentials and a target-specific deploy script must be configured separately before adding an Azure deployment job. V2 review-due filter and aging summary are deliberately absent — see assignment.

## Terraform backend setup
The Azure state Storage Account and private `tfstate` container must exist before Terraform can initialize its remote backend. Bootstrap them once with local state, then initialize the main configuration with the checked-in backend settings. From a terminal with Azure CLI signed in to the intended subscription:

```sh
cd infra
bash apply.sh
```

The root `infra/terraform.tfvars` supplies the FoundDesk input values, and `backend.tfbackend` supplies the remote state account, container, key, and subscription. The script runs Terraform with input prompts disabled and apply approval automatic, so it does not ask for variables, backend settings, or confirmation. The state account and private container must already exist, and the signed-in identity needs the Storage Blob Data Contributor role on the state account plus permission to create FoundDesk resources. Azure tenant MFA policy must also be satisfied; Terraform cannot bypass missing authorization or MFA.
