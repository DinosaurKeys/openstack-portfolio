variable "project_name" {
  type = string
}

variable "project_domain_id" {
  description = "ID of the identity domain in which to create the project."
  type        = string
}

variable "existing_user_id" {
  description = "ID of an existing Keystone user; Terraform does not create credentials."
  type        = string
}

variable "existing_role_id" {
  description = "ID of an existing role that grants the required project permissions."
  type        = string
}
