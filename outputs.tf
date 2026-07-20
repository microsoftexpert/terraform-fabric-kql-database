output "id" {
 value = fabric_kql_database.this.id
 description = "The GUID of this KQL Database. Primary output — consume wherever a downstream item (e.g. terraform-fabric-kql-queryset, a Real-Time Dashboard) needs to reference this database."
}

output "display_name" {
 value = fabric_kql_database.this.display_name
 description = "The KQL Database display name, as applied."
}

output "eventhouse_id" {
 value = try(fabric_kql_database.this.properties.eventhouse_id, null)
 description = "Computed parent Eventhouse GUID, as reported by the provider (echoes var.configuration.eventhouse_id)."
}

output "database_type" {
 value = try(fabric_kql_database.this.properties.database_type, null)
 description = "Computed database type (ReadWrite or Shortcut), as reported by the provider."
}

output "ingestion_service_uri" {
 value = try(fabric_kql_database.this.properties.ingestion_service_uri, null)
 description = "Computed data-ingestion service URI for this KQL Database."
}

output "query_service_uri" {
 value = try(fabric_kql_database.this.properties.query_service_uri, null)
 description = "Computed KQL query service URI for this KQL Database."
}
