#================================================
# aws/shared/outputs.tf
#================================================

output "ecr" {
  value = {
    for app, repo in aws_ecr_repository.this : app => {
      name           = repo.name
      arn            = repo.arn
      repository_url = repo.repository_url
    }
  }
}

# DNS 검증을 완료한 앱 인증서 ARN
output "acm_certificate_arn" {
  value = one(aws_acm_certificate_validation.app[*].certificate_arn)
}

# 가비아에 입력할 네임서버와 Hosted Zone ID를 출력한다.
output "route53_zone" {
  description = "Public Hosted Zone details for we-act.cloud"

  value = {
    domain       = aws_route53_zone.team.name
    zone_id      = aws_route53_zone.team.zone_id
    name_servers = aws_route53_zone.team.name_servers
  }
}