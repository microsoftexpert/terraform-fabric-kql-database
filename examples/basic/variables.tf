variable "workspace_id" {
 type = string
 description = "The GUID of the workspace this example KQL Database is created in. Supply terraform-fabric-workspace's `id` output."
}

variable "eventhouse_id" {
 type = string
 description = "The GUID of the parent Eventhouse this example KQL Database attaches to. Supply terraform-fabric-eventhouse's `id` output — a placeholder value stands in for that reference here so this example validates standalone."
}
