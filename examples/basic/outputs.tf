output "kql_database_id" {
 value = module.kql_database.id
 description = "The created KQL Database's GUID."
}

output "query_service_uri" {
 value = module.kql_database.query_service_uri
 description = "The KQL Database's computed KQL query service URI."
}
