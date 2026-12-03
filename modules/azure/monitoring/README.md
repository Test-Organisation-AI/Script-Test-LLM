# Azure Monitoring, Logging and Alerting Module

Creates `azurerm_monitor_diagnostic_setting` resources for a caller-provided set of Azure resource IDs. It forwards the requested diagnostic log categories and metric categories to an existing central Log Analytics workspace. The workspace is expected to be connected to Microsoft Sentinel; this module does not create a workspace, enable Sentinel, or configure workspace retention, encryption, archive, or immutability.

## Usage

```hcl
module "monitoring" {
  source = "./modules/monitoring"

  platform       = "fin"
  environment    = "production"
  component      = "payments"
  region         = "westeurope"
  workspace_region = "westeurope"
  service_class  = "Gold"

  log_analytics_workspace_id = var.central_log_analytics_workspace_id

  diagnostic_targets = {
    app_service = {
      resource_id       = azurerm_linux_web_app.this.id
      log_categories    = ["AppServiceHTTPLogs", "AppServiceConsoleLogs"]
      metric_categories = ["AllMetrics"]
    }
  }

  tags = {
    Owner              = "payments-team"
    CostCentre         = "CC-1100"
    Environment        = "Production"
    Application        = "payments"
    BusinessUnit       = "Finance"
    DataClassification = "Confidential"
    cost-center        = "CC-1100"
    owner              = "payments-team"
    environment        = "production"
    business-platform  = "fin"
    data-classification = "Confidential"
    service-class      = "Gold"
  }
}
```

The categories in `diagnostic_targets` must be supported by each target resource's diagnostic settings API. The input `region` is a caller-declared region for the targets; this module cannot infer a target's region from its resource ID. Use separate module instances if target resources or destinations span approved regions.

## Inputs

| Name | Description |
| --- | --- |
| `platform` | Platform identifier: `fin`, `hr`, `eng`, `mfg`, `ops`, `prc`, `cus`, or `ent`. |
| `environment` | `development`, `staging-uat`, `production`, `test`, or `disaster-recovery`. |
| `component` | Name component; defaults to `monitoring`. |
| `region` | Declared target region, restricted to `westeurope` or `northeurope`. |
| `workspace_region` | Workspace region, restricted to `westeurope` or `northeurope`. |
| `log_analytics_workspace_id` | Existing central Log Analytics workspace resource ID. |
| `diagnostic_targets` | Map of target key, resource ID, log categories, and metric categories. At least one target is required. |
| `service_class` | `Bronze`, `Silver`, or `Gold`; production permits only Silver or Gold. |
| `tags` | Non-empty mandatory organization and client tag map. Validates cost-center values. Diagnostic settings are not taggable, so apply these tags to taggable resources separately. |

## Outputs

| Name | Description |
| --- | --- |
| `diagnostic_setting_ids` | Diagnostic setting resource IDs keyed by target key. |
| `diagnostic_setting_names` | Generated diagnostic setting names keyed by target key. |

## Naming, location and operations

Names follow `nwd-<platform>-<env>[-<component>]`. Azure location inputs are restricted to the approved `westeurope` (Netherlands) and `northeurope` (Ireland) locations, enforcing the client's EU data residency direction. These inputs do not move resources or verify the actual location of an ID; confirm both target and workspace locations in the caller's configuration.

The central workspace and Sentinel integration are assumed to be provisioned and governed separately. Configure that workspace for customer-managed encryption where required, 90-day hot log retention and one-year archive retention, and ensure access controls and tamper protection meet the client's audit requirements. Diagnostic categories should be selected to include relevant audit, security, and application logs without unnecessarily collecting sensitive data.

Azure diagnostic settings do not expose a tags argument. `tags` is nevertheless validated so the calling deployment can consistently apply the client metadata to taggable resources. The module does not create the target resources, workspace, Sentinel, alerts, dashboards, backup services, or cost budgets. Manage production and non-production placement in separate subscriptions as required by the landing zone.

## Rules and patterns applied

- `LOC-Azure`, `CLI-004`: validate target and workspace region inputs against the approved Azure locations.
- `CLI-014`, `LZ-LOG-02`: require an existing Log Analytics workspace input intended to deliver logs to Microsoft Sentinel.
- `LZ-LOG-01`, `LZ-LOG-03`, `CTL-LOG-001`: route configured diagnostic categories to the central workspace. Workspace audit trail, retention, archive and tamper protection remain configuration responsibilities of the workspace owner.
- `CLI-018`, `LZ-FIN-02`, `FIN-PLATFORMS`, `CTL-FIN-001`: validate required tag metadata and approved cost-center values; tags must be applied separately to taggable resources.
- `POL-SLA-01`: production service class validation requires Silver or Gold. Workspace retention and service availability still need to meet the selected class.
- `LZ-ORG-04`: generate names using `nwd-<platform>-<env>[-<component>]`.
- Baseline pattern `PAT-042`: central monitoring and logging via Azure Monitor diagnostic settings and a shared Log Analytics destination.

Approval workflow decisions in `APR-01` through `APR-06` are process requirements and are not infrastructure controls in this module. Existing client modules were not supplied; the shared workspace is therefore taken as an input rather than created here.
