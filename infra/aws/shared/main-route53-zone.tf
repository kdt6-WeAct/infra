#================================================
# aws/shared/main-route53-zone.tf
#================================================

# we-act.cloud의 DNS를 관리할 Public Hosted Zone을 만든다.
resource "aws_route53_zone" "team" {
  name    = "we-act.cloud"
  comment = "Public hosted zone for the WeAct project"

  tags = {
    Name = "${local.namespace}-route53-main"
  }
}