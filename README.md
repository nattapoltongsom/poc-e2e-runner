# poc-e2e-runner

Central GitHub Actions Orchestrator POC demonstrating cross-repo `workflow_dispatch` with per-repo branch selection (`main`, feature branch, or `skip`) and waiting for all target deployments before running E2E.

## Setup Steps (Personal GitHub Account)

1. Create 4 empty repositories on your personal GitHub account:
   - `poc-e2e-runner`
   - `poc-e2e-auth0-test`
   - `poc-e2e-api-test`
   - `poc-e2e-mock-data-test`

2. Create a **Fine-Grained Personal Access Token**:
   - GitHub -> **Settings** -> **Developer settings** -> **Personal access tokens** -> **Fine-grained tokens** -> **Generate new token**
   - **Repository access**: *Only select repositories* -> select `poc-e2e-auth0-test`, `poc-e2e-api-test`, `poc-e2e-mock-data-test`
   - **Repository permissions**:
     - `Actions`: **Read and write**
     - `Contents`: **Read-only**
     - `Metadata`: **Read-only** (automatic)
   - Copy the generated token (`github_pat_...`).

3. Add Secret to `poc-e2e-runner`:
   - `poc-e2e-runner` -> **Settings** -> **Secrets and variables** -> **Actions** -> **New repository secret**
   - Name: `CROSS_REPO_TOKEN`
   - Value: `<your github_pat_...>`

4. Push all 4 local repos to your GitHub account (replace `<YOUR_GITHUB_USER>`):
   ```bash
   for repo in poc-e2e-runner poc-e2e-auth0-test poc-e2e-api-test poc-e2e-mock-data-test; do
     cd /Users/fuchs/Documents/repository/$repo
     git remote add origin https://github.com/<YOUR_GITHUB_USER>/$repo.git
     git push -u origin main
   done
   ```

5. Test Running Cross-Repo Orchestrator:
   - Open `poc-e2e-runner` -> **Actions** -> **E2E Orchestrator (Cross-Repo POC)** -> **Run workflow**
   - Try testing a feature branch on one repo (e.g., create `feat/demo` in `poc-e2e-api-test`, set `api_branch=feat/demo`, `mock_data_branch=skip`) and watch the parallel graph + Summary links!
