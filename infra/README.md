# Infrastructure

Deployed by the Self-Service Portal. Each `.dconf` file here holds the **inputs** for one deployment: which of your
organisation's Terraform modules to use (pinned to a commit), where to deploy it, and the values to pass. There is no
Terraform code in this repository: the pipeline fetches the module and runs it with these inputs.

- Deploy and redeploy from the portal: it checks every value against your Cloud Admin's settings first, then starts
  the pipeline and shows its link.
- Editing a `.dconf` file by hand skips those checks. Your organisation's cloud policies still apply.
