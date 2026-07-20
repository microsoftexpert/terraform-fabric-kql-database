variable "display_name" {
 type = string
 description = <<-EOT
 The KQL Database display name. Required by the provider. Should encode environment and purpose
 (e.g. "kdb-telemetry-raw-prod") — naming convention and folder structure remain the primary
 governance surface for this resource, even though it also supports `tags` (see this module suite's naming convention).
 EOT

 validation {
 condition = length(var.display_name) > 0
 error_message = "display_name must not be empty."
 }
}

variable "description" {
 type = string
 default = null
 description = <<-EOT
 Optional KQL Database description. The provider's own default is an empty string (""); this module
 leaves it `null` (omitted) unless the caller supplies one. Use this free-text field for
 ownership/purpose context that would otherwise live in a tag, per this module suite's naming convention.
 EOT
}

variable "workspace_id" {
 type = string
 description = <<-EOT
 The GUID of the workspace this KQL Database belongs to. Consume from terraform-fabric-workspace's `id`
 output. Fabric RBAC for this item type is workspace-scoped (there is no separate "Eventhouse
 Contributor" item-level role) — see this module's SCOPE.md.
 EOT

 validation {
 condition = length(var.workspace_id) > 0
 error_message = "workspace_id must not be empty."
 }
}

variable "folder_id" {
 type = string
 default = null
 description = <<-EOT
 Optional folder GUID to nest this KQL Database under. Defaults to workspace-root placement (`null`)
 — the secure/least-surprise default per this module suite's secure-by-default convention. Explicitly supply a
 `folder_id` (typically terraform-fabric-folder's `id` output) to place this KQL Database under a
 governed folder hierarchy.
 EOT
}

variable "format" {
 type = string
 default = "Default"
 description = <<-EOT
 The KQL Database format. The current provider schema (v1.12.0) accepts only "Default" — there is no
 other legal value today. Modeled as its own variable (rather than hard-coded in main.tf) with a
 validation{} block specifically so a caller's typo is caught at `terraform validate`, not silently
 ignored or rejected by the Fabric API at `apply`.
 EOT

 validation {
 condition = var.format == "Default"
 error_message = "format must be \"Default\" — it is the only legal value in the current fabric_kql_database schema (v1.12.0)."
 }
}

# ------------------------------------------------------------------------------------------------------
# PARENT-EVENTHOUSE CROSS-REFERENCE — CONFIRMED LIVE SHAPE (microsoft/fabric v1.12.0, provider_doc_id
# 12766477, terraform-registry MCP the live provider schema). The provider does NOT expose a flat top-level
# `eventhouse_id` argument on `fabric_kql_database` — the parent Eventhouse reference is a required field
# **nested inside** the resource's own `configuration` Attributes object, alongside `database_type` and
# (for "Shortcut"-type databases only) `source_cluster_uri` / `source_database_name` / invitation-token
# fields. This module mirrors that nesting exactly rather than flattening it to a bare scalar, per
# this module suite's code-standard convention's "mirror the provider's own block structure" rule.
#
# Unlike `fabric_eventhouse` (where the analogous `configuration` object is optional, defaulting to
# `null`), this module makes `configuration` a REQUIRED variable with no default — this module's entire
# design intent is a KQL Database that is always attached to (created inside) a parent Eventhouse via
# cross-module reference, per this module suite's recommended-authoring-order-and-this-module convention's SCOPE.md.
# Purely `definition`-driven KQL Database bootstrap with no Eventhouse attachment (which the provider
# does technically support — see Example 6-9 in the provider docs) is out of scope for this opinionated
# module; use the `fabric_kql_database` resource directly if that unattached-bootstrap shape is needed.
# ------------------------------------------------------------------------------------------------------
variable "configuration" {
 type = object({
 database_type = string
 eventhouse_id = string
 source_cluster_uri = optional(string)
 source_database_name = optional(string)
 })
 description = <<-EOT
 REQUIRED KQL Database creation configuration — this is the module's one distinguishing input beyond
 the universal workspace_id/folder_id shape, and it carries the parent-Eventhouse cross-reference.

 FORCE-NEW: any change to this object — including `database_type` or `eventhouse_id` — recreates the
 KQL Database; the provider does not support in-place mutation of this attribute (confirmed for the
 sibling `fabric_eventhouse.configuration`; treat as the same recreate-on-change behavior here pending
 live reconfirmation, since the provider's own doc text for this specific attribute doesn't repeat the
 sentence verbatim — see SCOPE.md § Provider gotchas).

 Object shape:
 database_type = string # REQUIRED — "ReadWrite" | "Shortcut"
 eventhouse_id = string # REQUIRED — the parent Eventhouse's GUID. Consume from
 # terraform-fabric-eventhouse's `id` output.
 source_cluster_uri = optional(string) # Shortcut only — URI of the source Eventhouse or Azure
 # Data Explorer cluster to follow (read-only shortcut)
 source_database_name = optional(string) # Shortcut only — name of the source database to follow

 `database_type = "ReadWrite"` creates a genuine read/write child database inside the parent
 Eventhouse. `database_type = "Shortcut"` creates a read-only shortcut following a source database in
 the same or a different Eventhouse/ADX cluster/tenant — `source_cluster_uri` / `source_database_name`
 (and, if the source requires one, an invitation token — see `var.invitation_token_wo`) are only legal
 when `database_type = "Shortcut"`.
 EOT

 validation {
 condition = contains(["ReadWrite", "Shortcut"], var.configuration.database_type)
 error_message = "configuration.database_type must be one of: ReadWrite, Shortcut."
 }

 validation {
 condition = length(var.configuration.eventhouse_id) > 0
 error_message = "configuration.eventhouse_id must not be empty — it is the parent Eventhouse's GUID (e.g. terraform-fabric-eventhouse's `id` output)."
 }

 validation {
 condition = var.configuration.database_type == "Shortcut" || (var.configuration.source_cluster_uri == null && var.configuration.source_database_name == null)
 error_message = "configuration.source_cluster_uri and configuration.source_database_name are only valid when configuration.database_type = \"Shortcut\"."
 }
}

variable "invitation_token_wo" {
 type = string
 default = null
 sensitive = true
 description = <<-EOT
 Optional write-only invitation token used to follow a source database when
 `configuration.database_type = "Shortcut"` and the source requires an invitation (cross-tenant
 shortcuts, some ADX cluster follower setups). Passed straight through to the provider's write-only
 `configuration.invitation_token_wo` argument (Terraform 1.11+ write-only arguments — supported here
 since this module pins `required_version >= 1.12.0`), which the provider never persists to state.

 This module deliberately does NOT expose the older, deprecated `configuration.invitation_token`
 argument — that variant is sensitive but NOT write-only, so the Fabric provider persists it into
 Terraform state and plan files, which conflicts with this module suite's secure-by-default convention's "secrets are
 always out of band" rule. Source this value from Key Vault / a pipeline secret store — never a
 literal value in any `.tf` file, example, or README, per this module suite's style conventions.

 Requires a matching `invitation_token_wo_version` bump whenever the token value itself changes (the
 write-only argument pattern uses the version number, not the token value, to detect that an update is
 needed — see https://developer.hashicorp.com/terraform/language/resources/ephemeral#write-only-arguments).
 EOT

 validation {
 condition = var.invitation_token_wo == null || var.configuration.database_type == "Shortcut"
 error_message = "invitation_token_wo is only valid when configuration.database_type = \"Shortcut\"."
 }
}

variable "invitation_token_wo_version" {
 type = number
 default = null
 description = <<-EOT
 Version marker for `invitation_token_wo`. Bump this whenever the underlying token value changes so
 Terraform knows to re-send the write-only argument on the next apply — the token value itself is
 never persisted to state, so Terraform cannot diff it directly.
 EOT

 validation {
 condition = var.invitation_token_wo_version == null || var.invitation_token_wo != null
 error_message = "invitation_token_wo_version is only meaningful when invitation_token_wo is set."
 }
}

variable "definition" {
 type = map(object({
 source = string
 tokens_delimiter = optional(string, "{{}}")
 tokens = optional(map(string), {})
 processing_mode = optional(string, "None")
 parameters = optional(set(object({
 type = string
 find = string
 value = string
 })), [])
 }))
 default = {}
 description = <<-EOT
 Optional KQL Database definition parts, keyed by the provider's own definition-part path — mirrors
 the provider's path-keyed Attributes Map schema exactly (confirmed live shape, microsoft/fabric
 v1.12.0). For a KQL Database this typically carries database properties and/or DDL/schema
 bootstrap scripts rather than notebook content. Follows the house pattern established by
 terraform-fabric-lakehouse; see this module suite's what-makes-fabric-modules-different-and convention
 this module suite's worked example.

 Accepted keys for `format = "Default"` (the only current format): "DatabaseProperties.json",
 "DatabaseSchema.kql"

 Each value:
 source = string # REQUIRED — path to a local file readable at plan time; may
 # contain Go-template token placeholders ({{.TokenName }})
 tokens_delimiter = optional(string, "{{}}") # one of "<<>>", "@{}@", "____", "{{}}"
 tokens = optional(map(string), {}) # key/value substitutes for the delimiter above
 processing_mode = optional(string, "None") # one of "GoTemplate", "None", "Parameters" —
 # PROVIDER default is "GoTemplate"; this module's default is
 # overridden to "None" (no implicit template substitution)
 # per this module suite's conventions § Secure-by-default — the caller must opt in
 # explicitly to enable substitution
 parameters = optional(set(object({
 type = string # "JsonPathReplace" | "TextReplace"
 find = string
 value = string
 })), [])

 UNCONFIRMED INTERACTION WITH `configuration`: the sibling `fabric_eventhouse` resource's docs
 explicitly state that its `configuration` and `definition` arguments cannot be used together. The
 `fabric_kql_database` docs do not repeat that sentence verbatim, but share the identical two-mode
 creation architecture (both `configuration` and `definition` are optional Attributes with the same
 "any change recreates the item" framing). Since this module always populates `configuration`
 (REQUIRED — see that variable), this module's own example library (examples/complete) deliberately
 combines a populated `configuration` with a non-empty `definition` DDL-bootstrap part — a reasonable
 inference is that this is safe for `fabric_kql_database` specifically (unlike `fabric_eventhouse`)
 because the two arguments govern non-overlapping concerns here: `configuration` decides how the
 database is attached/created (ReadWrite vs. Shortcut, parent Eventhouse), while `definition` seeds
 schema/DDL content into it, whereas on `fabric_eventhouse` both `configuration` and its
 `EventhouseProperties.json` definition part can describe overlapping top-level Eventhouse properties.
 This inference is NOT independently confirmed against a live tenant — treat it as a documented
 assumption and reconfirm via a live plan/apply in a non-prod tenant before relying on it, per SCOPE.md
 § Provider gotchas. Leave `definition` empty (`{}`, the default) to avoid the question entirely.
 EOT

 validation {
 condition = alltrue([
 for k in keys(var.definition): contains(["DatabaseProperties.json", "DatabaseSchema.kql"], k)
 ])
 error_message = "Each definition key must be one of the accepted Default-format part paths: DatabaseProperties.json, DatabaseSchema.kql."
 }

 validation {
 condition = alltrue([
 for v in values(var.definition): contains(["<<>>", "@{}@", "____", "{{}}"], v.tokens_delimiter)
 ])
 error_message = "Each definition part's tokens_delimiter must be one of: \"<<>>\", \"@{}@\", \"____\", \"{{}}\"."
 }

 validation {
 condition = alltrue([
 for v in values(var.definition): contains(["GoTemplate", "None", "Parameters"], v.processing_mode)
 ])
 error_message = "Each definition part's processing_mode must be one of: GoTemplate, None, Parameters."
 }

 validation {
 condition = alltrue(flatten([
 for v in values(var.definition): [
 for p in v.parameters: contains(["JsonPathReplace", "TextReplace"], p.type)
 ]
 ]))
 error_message = "Each definition part's parameters[].type must be one of: JsonPathReplace, TextReplace."
 }
}

variable "definition_update_enabled" {
 type = bool
 default = true
 description = <<-EOT
 Whether to update the KQL Database's definition when its source content changes. Matches the
 provider's own default (`true`). Set `false` to bootstrap a definition once at creation time and
 never let subsequent `terraform apply` runs push local source-file changes back into the KQL
 Database.
 EOT
}

variable "tags" {
 type = set(string)
 default = []
 description = <<-EOT
 Optional set of `fabric_tag` GUIDs to associate with this KQL Database (e.g.
 `fabric_tag.this["pii"].id` from terraform-fabric-tag, once authored). This is NOT a free-form
 key/value tag map — it is a closed reference-set of existing `fabric_tag` resource IDs, matching the
 provider's own `tags` argument name directly; see this module suite's naming convention. Empty by default —
 naming convention and folder placement remain the primary governance surface.
 EOT
}

variable "timeouts" {
 type = object({
 create = optional(string)
 read = optional(string)
 update = optional(string)
 delete = optional(string)
 })
 default = null
 description = <<-EOT
 Optional per-operation timeout overrides for `fabric_kql_database`. Each value is a duration string
 (e.g. "30m", "1h"). Omit any operation to use the provider's default.

 NOTE: in the live v1.12.0 schema, `timeouts` is a Plugin Framework nested Attribute on this
 resource, not a classic SDKv2 Block — main.tf assigns it directly with `=`, never a
 `dynamic "timeouts"` block.
 EOT
}
