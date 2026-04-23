variable "bucket_raw_name" {
  type        = string
  description = "Unique name for raw bucket"
  default     = "Raw"
}

variable "bucket_trusted_name" {
  type        = string
  description = "Unique name for trusted bucket"
  default     = "Trusted"
}

variable "bucket_client_name" {
  type        = string
  description = "Unique name for client bucket"
  default     = "Client"
}