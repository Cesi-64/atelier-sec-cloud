variable "location" {
  description = "Région Azure"
  type        = string
  default     = "francecentral"
}

variable "rg_name" {
  description = "Groupe de ressources de l'atelier 3"
  type        = string
  default     = "rg-inf250-a3"
}

variable "ip_admin" {
  description = "Adresses IP publiques autorisées à joindre le stockage et le Key Vault (poste de l'administrateur)"
  type        = list(string)
}

variable "secret_expiration" {
  description = "Date d'expiration du secret (RFC 3339) : impose une rotation"
  type        = string
  default     = "2027-06-30T00:00:00Z"
}
