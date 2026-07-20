# SCOPE.md — terraform-fabric-kql-database

## Design intent / In scope / Out of scope

**Standalone** module. Owns a single keystone item, `fabric_kql_database.this`, with no directly-owned
child records. It references `workspace_id` (and optionally `folder_id`, `tags`) by ID from sibling
modules, and — the field that makes this module distinctive — a **required** parent-Eventhouse reference
nested inside `configuration.eventhouse_id`, consumed from `terraform-fabric-eventhouse`'s `id` output. It
does not manage the workspace, folder, capacity, tags, or the parent Eventhouse itself.

**In scope:** `fabric_kql_database.this` — single instance.

**Out of scope / consumed by id:** `workspace_id` (`terraform-fabric-workspace`), `folder_id`
(`terraform-fabric-folder`, optional), `configuration.eventhouse_id` (**`terraform-fabric-eventhouse`**,
required), `tags` (`terraform-fabric-tag`, optional).

## Consumes

| Input | Type | Source module |
|---|---|---|
| `workspace_id` | `string` | `terraform-fabric-workspace` (`id` output) |
| `folder_id` | `string` (optional) | `terraform-fabric-folder` (`id` output) |
| `configuration.eventhouse_id` | `string` (**required**, nested inside `configuration`) | **`terraform-fabric-eventhouse`** (`id` output) — the confirmed real field name/shape; not a bare top-level `eventhouse_id` scalar |
| `tags` | `set(string)` (optional) | `terraform-fabric-tag` (`id` outputs, once authored) |

## 🔑 Required Fabric / Entra Permissions

- **Fabric:** Workspace **Contributor** (or higher) on the target workspace — the workspace that owns
  both the parent Eventhouse and this KQL Database. Fabric RBAC in the current model is workspace-scoped,
  not item-scoped, so no separate "Eventhouse Contributor" role is expected to exist — this assumption is
  documented, not independently confirmed against a live tenant this session.
- **Entra:** the calling Service Principal (or Managed Identity) must be covered by the tenant's "Service
  principals can use Fabric APIs" setting.
- For `database_type = "Shortcut"` sourcing an external Azure Data Explorer cluster, the calling principal
  (or the invitation-token flow) additionally needs read access on that source cluster/database.
- If `tags` is populated, the calling principal needs read access to the referenced `fabric_tag`
  resources.

> ⚠️ Not independently verified against a live tenant this session — confirm against current Fabric RBAC
> documentation before relying on this as a complete list for a production rollout.

## Microsoft Fabric Prerequisites

- The capacity backing the target workspace must be in **`Active`** state (not paused) for KQL Database
  create/read operations.
- The **parent Eventhouse must already exist and be reachable** — this module has no visibility into
  whether the Eventhouse ID it is given is actually valid/active beyond what a normal Terraform reference
  and apply-ordering gives it.
- The tenant's **"Service principals can use Fabric APIs"** setting must already be enabled in the Fabric
  Admin Portal before any SPN/MSI auth call succeeds at all.

**Delegated-auth exception:** KQL Database create/read/update/delete is not among the documented
delegated-auth-only surfaces in this module suite's conventions § Authentication model — SPN/MSI auth is expected to work for
this resource. Reconfirm against the live provider changelog since this is a fast-moving area.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | KQL Database GUID | `terraform-fabric-kql-queryset` (plausible downstream sibling) |
| `display_name` | KQL Database display name | Informational |
| `eventhouse_id` | Computed parent Eventhouse GUID | Informational |
| `database_type` | Computed database type (`ReadWrite`/`Shortcut`) | Informational |
| `ingestion_service_uri` | Computed data-ingestion service URI | Data-plane tooling outside Terraform |
| `query_service_uri` | Computed KQL query service URI | Data-plane tooling / `terraform-fabric-kql-queryset` |

## Provider gotchas

- **Confirmed:** the parent-Eventhouse reference is `configuration.eventhouse_id`, not a top-level
  `eventhouse_id` argument — verified against the live v1.12.0 Argument Reference via the
  terraform-registry MCP (the live provider schema, provider_doc_id `12766477`).
- `configuration` is force-new: any change (including `database_type` or `eventhouse_id`) recreates the
  KQL Database.
- **Unconfirmed inference:** whether `configuration` and `definition` are mutually exclusive on this
  resource, the way they are documented to be on the sibling `fabric_eventhouse`. This module's own
  examples combine both, on the reasoning that the two arguments govern non-overlapping concerns here
  (attachment vs. schema content) — reconfirm against a live plan/apply before relying on this in
  production.
- `configuration.invitation_token` (deprecated, sensitive, NOT write-only) is deliberately excluded from
  this module's variable surface — only the write-only `invitation_token_wo` / `invitation_token_wo_version`
  pair is exposed, per this module suite's secure-by-default convention's "secrets always out of band" rule.
- `configuration`/`definition`/`timeouts` are Plugin Framework nested Attributes — assigned with `=`, never
  `dynamic`.

## Design decisions

`configuration` is modeled as a **required** variable (no default), unlike `fabric_eventhouse`'s optional
`configuration` — this module's whole design intent is a KQL Database that is always attached to a parent
Eventhouse via cross-module reference, per this module suite's recommended authoring order(data-engineering /
real-time-intelligence item modules are meant to compose against already-created parent items). Purely
`definition`-driven KQL Database bootstrap with no Eventhouse attachment — which the provider itself
technically supports — is out of scope for this opinionated module.

`invitation_token_wo` / `invitation_token_wo_version` are kept as separate top-level variables rather than
nested inside the `configuration` object variable specifically so they can be marked `sensitive = true`
individually without redacting the non-secret `database_type`/`eventhouse_id` fields from plan output.

`tags` follows the same house convention established by `terraform-fabric-lakehouse` — the variable name
matches the resource's own `tags` argument directly.
