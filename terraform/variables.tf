variable "enable_nat" {
  description = "NAT Gatewayを作成するか。EC2で作業するときだけtrueにする（ADR-0001）"
  type        = bool
  default     = false
}

variable "enable_alb" {
  description = "ALBを作成し、アプリをInternetに公開するか"
  type        = bool
  default     = false
}
