#================================================
# aws/modules/platform/main-secret.tf
# Grafana 관리자 비밀번호. External Secrets 가 k8s/monitoring/grafana-secret.yaml 로 가져간다
#================================================

# ephemeral + write-only: 비밀번호가 plan · state 에 남지 않는다
ephemeral "random_password" "grafana" {
  length = 24

  # 시작할 때 명령 인자로 넘기는 값이라 특수문자를 쓰지 않는다
  special = false
}

resource "aws_secretsmanager_secret" "grafana" {
  name        = "${local.namespace}/grafana-admin"
  description = "Grafana admin account"

  # 실습용: destroy 후 같은 이름으로 바로 다시 만들 수 있게 한다
  recovery_window_in_days = 0

  tags = {
    Name = "${local.namespace}/grafana-admin"
  }
}

# 비밀번호를 바꾸려면 secret_string_wo_version 을 1 올리고, Secret 이 갱신되면 Grafana 를 재시작한다
resource "aws_secretsmanager_secret_version" "grafana" {
  secret_id = aws_secretsmanager_secret.grafana.id

  secret_string_wo = jsonencode({
    username = "admin"
    password = ephemeral.random_password.grafana.result
  })
  secret_string_wo_version = 1
}
