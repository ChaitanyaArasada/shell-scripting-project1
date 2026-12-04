# shell-scripting-project1

A least-privilege GitHub access audit that reports repository collaborators, their effective access roles, and commits made during the previous 24 hours. It can run locally or as a daily GitHub Actions workflow.

For organization-owned repositories, GitHub's collaborator endpoint includes outside collaborators, direct collaborators, team members, members with default organization access, and organization owners. The reported role is the highest effective role across grants. The API does not identify which source granted that role, so use this report to review access and confirm the granting path in GitHub before making permission changes.

## Run locally

Requirements: Bash, GNU date, curl, and jq.

Set a GitHub token and repository names:

    export GH_TOKEN="your-token"
    export AUDIT_REPOSITORIES="owner/private-repo"
    # For multiple repositories, use one name per line:
    AUDIT_REPOSITORIES="$(printf '%s\n' owner/private-repo owner/another-private-repo)"
    bash github-api/list-users.sh

The API request is read-only and a fine-grained token needs Metadata: read access to every target repository. GitHub also requires the authenticated account or app identity to have write, maintain, or admin access on each repository to list its collaborators. For a classic personal access token, GitHub documents the repo and read:org scopes. Organization policies or SSO may require token approval.

## Daily email report

The workflow at .github/workflows/access-audit.yml runs every day at 10:00 AM Asia/Kolkata and can also be started manually from the Actions tab. It emails the effective access list and the previous 24 hours of commits.

Add these repository settings to Settings → Secrets and variables → Actions:

### Repository variable

- AUDIT_REPOSITORIES: one owner/repository per line. Include the private production repositories to audit.

### Repository secrets

- AUDIT_GH_TOKEN: a fine-grained token with Metadata: read for each target repository. The identity behind the token must also have write, maintain, or admin access to list collaborators.
- SMTP_HOST: your email provider's SMTP server.
- SMTP_PORT: usually 465 for SSL or 587 for STARTTLS. If omitted, the workflow defaults to 587.
- SMTP_USERNAME: the SMTP account username.
- SMTP_PASSWORD: SMTP password or app password.
- MAIL_FROM: sender address accepted by the SMTP account.

The recipient is chaitanyaarasada300@gmail.com by default. Set the Actions variable MAIL_TO to change it. Keep tokens and mail credentials in GitHub Actions secrets; never commit them to the repository.

GitHub Actions schedules may be delayed during high platform load. Merge the workflow to the default branch before the daily schedule becomes active.
