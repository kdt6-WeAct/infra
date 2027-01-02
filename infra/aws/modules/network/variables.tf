#================================================
# aws/modules/network/variables.tf
#================================================

variable "namespace" {
  type = string
}

variable "vpc_cidr_block" {
  type = string
}

# 서브넷 계층(public · private · db)마다 AZ별 CIDR
#   예) { a = { availability_zone = "ap-northeast-2a", public = "10.0.0.0/24", private = "10.0.32.0/19", db = "10.0.16.0/24" } }
variable "zones" {
  type = map(object({
    availability_zone = string
    public            = string
    private           = string
    db                = string
  }))
}

# VPN 게이트웨이의 BGP 번호. Azure 쪽 번호와 달라야 한다
variable "vpn_amazon_side_asn" {
  type = number
}
