# examples/complete — providers.tf
#
# Plan-only example. This file declares the provider requirement only — it deliberately carries no
# provider "fabric" {} configuration block. Per this module suite's conventions § Provider pinning & boundaries, authentication
# (Service Principal or Managed Identity) is always the caller's concern, configured once at the root of
# whatever real Terraform configuration wires this example's pattern in.

terraform {
 required_version = ">= 1.12.0"
 required_providers {
 fabric = {
 source = "microsoft/fabric"
 version = "~> 1.12.0"
 }
 }
}
