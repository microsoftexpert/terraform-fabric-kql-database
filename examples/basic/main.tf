# examples/basic — a plain ReadWrite KQL Database attached to a parent Eventhouse, no definition,
# workspace root placement. This is the module's minimal required-input shape: workspace_id and
# configuration (database_type + eventhouse_id) are the only two inputs that are not defaulted.

module "kql_database" {
 source = "../.."

 display_name = "kdb-telemetry-raw-dev"
 description = "Raw telemetry KQL Database (dev). Owner: Data Engineering."
 workspace_id = var.workspace_id

 configuration = {
 database_type = "ReadWrite"
 eventhouse_id = var.eventhouse_id
 }
}
