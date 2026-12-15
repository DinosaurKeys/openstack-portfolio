terraform {
  required_version = ">= 1.5.0"
  required_providers {
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = "= 3.5.1"
    }
  }
}

# Authenticate using OS_* environment variables scoped to the NEW project.
provider "openstack" {
  endpoint_overrides = {
    identity = var.keystone_endpoint
    network  = var.neutron_endpoint
  }
}

data "openstack_identity_auth_scope_v3" "current" {
  name         = "current"
  set_token_id = false
}

data "openstack_networking_network_v2" "external" {
  name     = var.external_network_name
  external = true
}

resource "terraform_data" "scope_guard" {
  input = var.expected_project_id
  lifecycle {
    precondition {
      condition     = data.openstack_identity_auth_scope_v3.current.project_id == var.expected_project_id
      error_message = "Authentication must be scoped to expected_project_id, not the existing site project."
    }
    precondition {
      condition     = data.openstack_networking_network_v2.external.id == var.external_network_id
      error_message = "external_network_name and external_network_id must refer to the same external network."
    }
  }
}

resource "openstack_networking_network_v2" "portfolio" {
  name           = "${var.name_prefix}-network"
  admin_state_up = true
  depends_on     = [terraform_data.scope_guard]
  lifecycle {
    prevent_destroy = true
  }
}

resource "openstack_networking_subnet_v2" "portfolio" {
  name            = "${var.name_prefix}-subnet"
  network_id      = openstack_networking_network_v2.portfolio.id
  cidr            = var.subnet_cidr
  ip_version      = 4
  dns_nameservers = var.dns_nameservers
}

resource "openstack_networking_router_v2" "portfolio" {
  name                = "${var.name_prefix}-router"
  external_network_id = var.external_network_id
  depends_on          = [terraform_data.scope_guard]
}

resource "openstack_networking_router_interface_v2" "portfolio" {
  router_id = openstack_networking_router_v2.portfolio.id
  subnet_id = openstack_networking_subnet_v2.portfolio.id
}

resource "openstack_networking_secgroup_v2" "portfolio" {
  name                 = "${var.name_prefix}-web"
  description          = "Restricted HTTP preview and SSH management"
  delete_default_rules = false
  depends_on           = [terraform_data.scope_guard]
}

resource "openstack_networking_secgroup_rule_v2" "http" {
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 80
  port_range_max    = 80
  remote_ip_prefix  = var.http_allowed_cidr
  security_group_id = openstack_networking_secgroup_v2.portfolio.id
}

resource "openstack_networking_secgroup_rule_v2" "ssh" {
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 22
  port_range_max    = 22
  remote_ip_prefix  = var.ssh_allowed_cidr
  security_group_id = openstack_networking_secgroup_v2.portfolio.id
}

resource "openstack_networking_port_v2" "portfolio" {
  name               = "${var.name_prefix}-port"
  network_id         = openstack_networking_network_v2.portfolio.id
  security_group_ids = [openstack_networking_secgroup_v2.portfolio.id]
  fixed_ip {
    subnet_id = openstack_networking_subnet_v2.portfolio.id
  }
}

resource "openstack_compute_instance_v2" "portfolio" {
  name         = "${var.name_prefix}-vm"
  image_id     = var.image_id
  flavor_id    = var.flavor_id
  key_pair     = var.keypair_name
  config_drive = true
  network {
    port = openstack_networking_port_v2.portfolio.id
  }
}

resource "openstack_networking_floatingip_v2" "portfolio" {
  pool       = var.external_network_name
  depends_on = [terraform_data.scope_guard]
}

resource "openstack_networking_floatingip_associate_v2" "portfolio" {
  floating_ip = openstack_networking_floatingip_v2.portfolio.address
  port_id     = openstack_networking_port_v2.portfolio.id
  depends_on  = [openstack_networking_router_interface_v2.portfolio]
}

output "floating_ip" {
  value = openstack_networking_floatingip_v2.portfolio.address
}
output "instance_id" {
  value = openstack_compute_instance_v2.portfolio.id
}
output "port_id" {
  value = openstack_networking_port_v2.portfolio.id
}
