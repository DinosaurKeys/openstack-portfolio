terraform {
  required_version = ">= 1.5.0"
  required_providers {
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = "= 3.5.1"
    }
  }
}

# Authenticate with OS_* environment variables scoped to an existing project
# whose identity has permission to create projects and grant the chosen role.
provider "openstack" {}

resource "openstack_identity_project_v3" "portfolio" {
  name        = var.project_name
  domain_id   = var.project_domain_id
  description = "Isolated portfolio project managed by Terraform"
  enabled     = true

  lifecycle {
    prevent_destroy = true
  }
}

resource "openstack_identity_role_assignment_v3" "portfolio" {
  project_id = openstack_identity_project_v3.portfolio.id
  user_id    = var.existing_user_id
  role_id    = var.existing_role_id
}

output "project_id" {
  value = openstack_identity_project_v3.portfolio.id
}
