variable "enable_nat" {
  description = "NAT Gatewayを作成するか。EC2で作業するときだけtrueにする（ADR-0001）"
  type        = bool
  default     = false
}
