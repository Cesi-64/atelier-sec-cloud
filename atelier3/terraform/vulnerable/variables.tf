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

variable "min_tls" {
  description = "Version TLS minimale du compte de stockage (volontairement obsolète ici)"
  type        = string
  default     = "TLS1_0"
}
