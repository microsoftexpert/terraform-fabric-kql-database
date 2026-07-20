# terraform-fabric-kql-database — main.tf
#
# A thin, total renderer over fabric_kql_database.this — the sole keystone resource in this standalone
# module. `configuration` and `definition` are Terraform Plugin Framework nested Attributes on this
# resource (confirmed live schema, microsoft/fabric v1.12.0), not classic SDKv2 nested Blocks, so both
# are assigned directly with `=` below — never wrapped in a `dynamic` block.
#
# `configuration` is always populated here (var.configuration is a REQUIRED module variable, not
# optional) — this module's whole design intent is a KQL Database attached to a parent Eventhouse via
# cross-module reference. `invitation_token_wo` / `invitation_token_wo_version` are kept as separate
# top-level variables (rather than nested inside the `configuration` object variable) specifically so
# they can be marked `sensitive = true` individually without redacting the non-secret
# database_type/eventhouse_id fields from plan output.
#
# `definition` is still rendered as `null` (not an empty map) whenever var.definition is left at its
# `{}` default, mirroring terraform-fabric-lakehouse/terraform-fabric-eventhouse — see variables.tf's
# UNCONFIRMED INTERACTION note on `configuration` + `definition` before ever populating both at once.

resource "fabric_kql_database" "this" {
 display_name = var.display_name
 description = var.description
 workspace_id = var.workspace_id
 folder_id = var.folder_id
 format = var.format

 configuration = {
 database_type = var.configuration.database_type
 eventhouse_id = var.configuration.eventhouse_id
 source_cluster_uri = var.configuration.source_cluster_uri
 source_database_name = var.configuration.source_database_name
 invitation_token_wo = var.invitation_token_wo
 invitation_token_wo_version = var.invitation_token_wo_version
 }

 definition = length(var.definition) > 0 ? {
 for path, part in var.definition: path => {
 source = part.source
 tokens_delimiter = part.tokens_delimiter
 tokens = part.tokens
 processing_mode = part.processing_mode
 parameters = part.parameters
 }
 }: null

 definition_update_enabled = var.definition_update_enabled

 tags = length(var.tags) > 0 ? var.tags: null

 timeouts = var.timeouts != null ? {
 create = var.timeouts.create
 read = var.timeouts.read
 update = var.timeouts.update
 delete = var.timeouts.delete
 }: null
}
