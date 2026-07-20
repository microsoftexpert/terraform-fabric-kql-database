# examples/complete — a ReadWrite KQL Database attached to a parent Eventhouse, with a DDL
# definition-bootstrap part, explicit folder placement, and a PII tag assignment.
#
# > 💡 configuration.eventhouse_id is this module's one distinguishing input — a cross-module reference
# > to terraform-fabric-eventhouse's `id` output, not a bare guessed scalar name (the provider nests this
# > field inside `configuration`, not at the resource's top level).

module "kql_database" {
 source = "../.."

 display_name = "kdb-telemetry-raw-prod"
 description = "Raw telemetry KQL Database, real-time intelligence domain — prod. Owner: Data Engineering."
 workspace_id = var.workspace_id
 folder_id = var.folder_id

 configuration = {
 database_type = "ReadWrite"
 eventhouse_id = var.eventhouse_id
 }

 definition = {
 "DatabaseSchema.kql" = {
 source = "${path.module}/files/DatabaseSchema.kql.tmpl"
 }
 }

 tags = [var.pii_tag_id]

 timeouts = {
 create = "30m"
 }
}

output "kql_database_id" {
 value = module.kql_database.id
}

output "eventhouse_id" {
 value = module.kql_database.eventhouse_id
}
