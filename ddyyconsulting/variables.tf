variable "cluster_name" {
  description = "Name of the OKE cluster."
  type        = string
  default     = "ddyy-oke"

  validation {
    condition     = length(var.cluster_name) >= 1 && length(var.cluster_name) <= 255
    error_message = "cluster_name must be between 1 and 255 characters."
  }
}

variable "node_count" {
  description = "Number of worker nodes in the node pool."
  type        = number
  default     = 2

  validation {
    condition     = var.node_count >= 1 && floor(var.node_count) == var.node_count
    error_message = "node_count must be a whole number >= 1."
  }
}

variable "node_ocpus" {
  description = "OCPUs per worker node. Total across all nodes must not exceed 4 (free tier ARM limit)."
  type        = number
  default     = 2

  validation {
    condition     = var.node_ocpus >= 1 && floor(var.node_ocpus) == var.node_ocpus
    error_message = "node_ocpus must be a whole number >= 1."
  }

  validation {
    condition     = var.node_ocpus * var.node_count <= 4
    error_message = "node_ocpus * node_count must not exceed 4 OCPUs total (free tier ARM limit)."
  }
}

variable "node_memory_in_gbs" {
  description = "Memory in GB per worker node. Total across all nodes must not exceed 24 GB (free tier ARM limit)."
  type        = number
  default     = 12

  validation {
    condition     = var.node_memory_in_gbs >= 1 && floor(var.node_memory_in_gbs) == var.node_memory_in_gbs
    error_message = "node_memory_in_gbs must be a whole number >= 1."
  }

  validation {
    condition     = var.node_memory_in_gbs * var.node_count <= 24
    error_message = "node_memory_in_gbs * node_count must not exceed 24 GB total (free tier ARM limit)."
  }
}

variable "boot_volume_size_in_gbs" {
  description = "Boot volume size in GB per worker node. Total must not exceed 200 GB (free tier block storage limit)."
  type        = number
  default     = 50

  # OCI minimum boot volume size is 50 GB.
  validation {
    condition     = var.boot_volume_size_in_gbs >= 50 && floor(var.boot_volume_size_in_gbs) == var.boot_volume_size_in_gbs
    error_message = "boot_volume_size_in_gbs must be a whole number >= 50 (OCI minimum)."
  }

  validation {
    condition     = var.boot_volume_size_in_gbs * var.node_count <= 200
    error_message = "boot_volume_size_in_gbs * node_count must not exceed 200 GB total (free tier block storage limit)."
  }
}

variable "ssh_public_key" {
  description = "SSH public key to authorize on worker nodes for debugging access. Defaults to ~/.ssh/langburd.pub if not set."
  type        = string
  default     = null
  sensitive   = true

  validation {
    condition     = var.ssh_public_key == null || can(regex("^(ssh-(rsa|ed25519)|ecdsa-sha2-nistp(256|384|521)) ", var.ssh_public_key))
    error_message = "ssh_public_key must be a valid OpenSSH public key (e.g. starting with 'ssh-ed25519' or 'ssh-rsa')."
  }
}

# Renamed from argocd_allowed_cidrs, which no longer described what this holds and
# invited confusion with ../ddyyconsulting-k8s's argocd_client_cidrs ("who may use
# ArgoCD"). A single TF_VAR_argocd_allowed_cidrs export shared between the two layers
# would have replaced the Cloudflare ranges here with one operator IP and cut the
# origin off from Cloudflare entirely.
variable "lb_extra_ingress_cidrs" {
  description = "Extra CIDR blocks allowed to reach the public LB on 80/443, in addition to Cloudflare's edge ranges. Normally empty; use it to temporarily reach the origin directly while debugging."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for c in var.lb_extra_ingress_cidrs : can(cidrhost(c, 0))])
    error_message = "Each entry in lb_extra_ingress_cidrs must be a valid CIDR (e.g. 203.0.113.4/32)."
  }
}

variable "certmanager_cf_token" {
  description = "Cloudflare API token for cert-manager DNS-01 (Zone:DNS:Edit + Zone:Zone:Read on the zone)."
  type        = string
  sensitive   = true
}

variable "argocd_admin_password_bcrypt" {
  description = "Bcrypt hash of the ArgoCD admin password."
  type        = string
  sensitive   = true
}

variable "argocd_admin_password_mtime" {
  description = "Fixed RFC3339 timestamp for argocdServerAdminPasswordMtime. Set ONCE (e.g. 2026-06-27T00:00:00Z). Changing it resets the admin password; do not use a dynamic value."
  type        = string
  default     = "2026-06-27T00:00:00Z"

  validation {
    condition     = can(formatdate("YYYY-MM-DD", var.argocd_admin_password_mtime))
    error_message = "argocd_admin_password_mtime must be an RFC3339 timestamp (e.g. 2026-06-27T00:00:00Z)."
  }
}

variable "argocd_notifications_slack_token" {
  description = "Slack bot token (xoxb-...) of the ArgoCD app in the ddyy workspace, scope chat:write. Stored in OCI Vault as argocd-notifications-slack-token."
  type        = string
  sensitive   = true

  validation {
    condition     = startswith(var.argocd_notifications_slack_token, "xoxb-")
    error_message = "argocd_notifications_slack_token must be a Slack bot token (starting with xoxb-)."
  }
}

variable "vaultwarden_admin_token_argon2" {
  description = "Argon2 PHC hash of the Vaultwarden admin panel token (generate with `vaultwarden hash` or `argon2`). Stored in OCI Vault as vaultwarden-admin-token."
  type        = string
  sensitive   = true

  validation {
    condition     = startswith(var.vaultwarden_admin_token_argon2, "$argon2")
    error_message = "vaultwarden_admin_token_argon2 must be an Argon2 PHC string (starting with $argon2), not a plain token."
  }
}

variable "vaultwarden_sso_client_id" {
  description = "Google OAuth client ID for Vaultwarden SSO (Google Cloud console, langburd.com org). Stored in OCI Vault as vaultwarden-sso-client-id."
  type        = string
  sensitive   = true

  validation {
    condition     = endswith(var.vaultwarden_sso_client_id, ".apps.googleusercontent.com")
    error_message = "vaultwarden_sso_client_id must be a Google OAuth client ID ending with .apps.googleusercontent.com."
  }
}

variable "vaultwarden_sso_client_secret" {
  description = "Google OAuth client secret for Vaultwarden SSO. Stored in OCI Vault as vaultwarden-sso-client-secret."
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.vaultwarden_sso_client_secret) > 0
    error_message = "vaultwarden_sso_client_secret must not be empty."
  }
}

variable "vaultwarden_smtp_username" {
  description = "Brevo SMTP login for Vaultwarden (…@smtp-brevo.com). Stored in OCI Vault as vaultwarden-smtp-username."
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.vaultwarden_smtp_username) > 0
    error_message = "vaultwarden_smtp_username must not be empty."
  }
}

variable "vaultwarden_smtp_password" {
  description = "Brevo SMTP key for Vaultwarden. Stored in OCI Vault as vaultwarden-smtp-password."
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.vaultwarden_smtp_password) > 0
    error_message = "vaultwarden_smtp_password must not be empty."
  }
}
