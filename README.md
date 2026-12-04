# shell-scripting-project1

A least-privilege GitHub access audit that reports repository collaborators, their effective access roles, and commits made during the previous 24 hours. It can run locally or as a daily GitHub Actions workflow.

For organization-owned repositories, GitHub's collaborator endpoint includes outside collaborators, direct collaborators, team members, members with default organization access, and organization owners. The reported role is the highest effective role across grants. The API does not identify which source granted that role, so use this report to review access and confirm the granting path in GitHub before making permission changes.

## Run locally

Requirements: Bash, curl, and jq.

Set a GitHub token and a newline-separated list of repositories:

    export GH_TOKEN="your-read-only-token"
    export AUDIT_REPOSITORIES="owner/private-repo
    owner/another-private-repo"
    bash github-api/list-users.sh

Use a fine-grained personal access token with Metadata: read access to every target repository. The authenticated account must be able to view the repositories and their access lists. For a classic personal access token, GitHub documents the repo and read:org scopes for this endpoint. Organization policies or SSO may also require token approval.

## Daily email report

The workflow at .github/workflows/access-audit.yml runs every day at 10:00 AM Asia/Kolkata and can also be started manually from the Actions tab. It emails the effective access list and the previous 24 hours of commits.

Add these repository settings to Settings → Secrets and variables → Actions:

### Repository variable

- AUDIT_REPOSITORIES: one owner/repository per line. Include the private production repositories to audit.

### Repository secrets

- AUDIT_GH_TOKEN: the read-only GitHub token described above.
- SMTP_HOST: your email provider's SMTP server.
- SMTP_PORT: usually 465 for SSL or 587 for STARTTLS.
- SMTP_USERNAME: the SMTP account username.
- SMTP_PASSWORD: SMTP password or app password.
- MAIL_FROM: sender address accepted by the SMTP account.

The recipient is chaitanyaarasada300@gmail.com by default. Set the Actions variable MAIL_TO to change it. Keep tokens and mail credentials in GitHub Actions secrets; never commit them to the repository.

GitHub Actions schedules may be delayed during high platform load. Merge the workflow to the default branch before the daily schedule becomes active.
