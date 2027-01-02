#================================================
# aws/modules/network/main-vpn.tf
# Azure 와 연결할 VPN 의 AWS 쪽 입구. 터널은 Azure 게이트웨이의 공인 IP 가 나온 뒤에 추가한다
#================================================

resource "aws_vpn_gateway" "this" {
  vpc_id          = aws_vpc.this.id
  amazon_side_asn = var.vpn_amazon_side_asn

  tags = {
    Name = "${local.namespace}-vgw-main"
  }
}

# Azure 로 가는 경로를 db 서브넷에만 넣는다. VPN 은 DB 복제에만 쓴다
resource "aws_vpn_gateway_route_propagation" "db" {
  for_each = { for k, v in local.subnet : k => v if v.tier == "db" }

  vpn_gateway_id = aws_vpn_gateway.this.id
  route_table_id = aws_route_table.this[each.key].id
}
