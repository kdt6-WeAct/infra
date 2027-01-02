#================================================
# aws/modules/alerting/variables.tf
#================================================

variable "namespace" {
  type = string
}

# 감시할 RDS 의 식별자
variable "rds_identifier" {
  type = string
}

# Slack Webhook 주소가 들어 있는 시크릿 이름 (키: url). Alertmanager 와 같은 것을 쓴다
variable "slack_secret_name" {
  type = string
}

# 5XX 를 감시할 ALB { 이름 = "app/<ALB 이름>/<ID>" }
variable "albs" {
  type    = map(string)
  default = {}
}
