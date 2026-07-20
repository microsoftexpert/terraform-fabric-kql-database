variable "workspace_id" {
 type = string
 description = "The GUID of the workspace this example KQL Database is created in. Supply terraform-fabric-workspace's `id` output."
}

variable "eventhouse_id" {
 type = string
 description = "The GUID of the parent Eventhouse this example KQL Database attaches to. In a real composition, supply terraform-fabric-eventhouse's `id` output directly, e.g. module.eventhouse.id."
}

variable "folder_id" {
 type = string
 description = "The GUID of the governed folder to nest this KQL Database under. Supply terraform-fabric-folder's `id` output (e.g. a \"real-time/\" folder)."
}

variable "pii_tag_id" {
 type = string
 description = "The GUID of the pre-existing fabric_tag resource marking PII-bearing content. Supply terraform-fabric-tag's `id` output for the relevant tag."
}
