variable "keystone_endpoint" {
  description = "Verified HTTPS Keystone endpoint."
  type        = string
}
variable "neutron_endpoint" {
  description = "Verified HTTPS Neutron endpoint including /v2.0/."
  type        = string
}
variable "expected_project_id" {
  description = "ID output from the identity root; used to guard provider scope."
  type        = string
}
variable "name_prefix" {
  type    = string
  default = "portfolio-preview"
}
variable "subnet_cidr" {
  description = "Non-overlapping IPv4 CIDR chosen for the new tenant."
  type        = string
  validation {
    condition     = can(cidrnetmask(var.subnet_cidr))
    error_message = "Provide a valid IPv4 CIDR."
  }
}
variable "dns_nameservers" {
  description = "Reachable DNS resolvers for the tenant subnet."
  type        = list(string)
  default     = []
}
variable "external_network_id" {
  description = "ID of the externally routable Neutron network."
  type        = string
}
variable "external_network_name" {
  description = "Name of the same external network, used for floating IP allocation."
  type        = string
}
variable "image_id" {
  description = "ID of a cloud image visible to the new project."
  type        = string
}
variable "flavor_id" {
  description = "ID of a flavor visible to the new project."
  type        = string
}
variable "keypair_name" {
  description = "Name of an existing Nova keypair visible to the authenticated user."
  type        = string
}
variable "ssh_allowed_cidr" {
  description = "Single IPv4 management host permitted SSH access."
  type        = string
  validation {
    condition     = can(cidrnetmask(var.ssh_allowed_cidr)) && try(tonumber(split("/", var.ssh_allowed_cidr)[1]) == 32, false)
    error_message = "Provide a single IPv4 host as a /32 CIDR."
  }
}

variable "http_allowed_cidr" {
  description = "IPv4 CIDR permitted to reach the temporary HTTP preview."
  type        = string
  validation {
    condition     = can(cidrnetmask(var.http_allowed_cidr))
    error_message = "Provide a valid IPv4 CIDR."
  }
}
