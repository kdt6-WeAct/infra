#================================================
# aws/modules/database/main-secret.tf
# 앱 전용 DB 계정의 접속 정보. DB 안의 계정은 k8s/db-account 의 Job 이 이 값으로 만든다
# (RDS 가 VPC 안에 있어서 GitHub Actions 의 Terraform 은 DB 에 접속할 수 없다)
#================================================

# ephemeral + write-only: 비밀번호가 plan · state 에 남지 않는다
ephemeral "random_password" "app" {
  length = 40

  # Job 이 SQL 에 넣는 값이라 따옴표 같은 특수문자를 쓰지 않는다
  special = false
}

resource "aws_secretsmanager_secret" "app" {
  name        = "${local.namespace}/was-db"
  description = "MySQL app account for was"

  # 실습용: destroy 후 같은 이름으로 바로 다시 만들 수 있게 한다
  recovery_window_in_days = 0

  tags = {
    Name = "${local.namespace}/was-db"
  }
}

# 비밀번호를 바꾸려면 secret_string_wo_version 을 1 올리고, k8s/db-account 의 Job 을 다시 실행한다
resource "aws_secretsmanager_secret_version" "app" {
  secret_id = aws_secretsmanager_secret.app.id

  secret_string_wo = jsonencode({
    username = local.rds.app_username
    password = ephemeral.random_password.app.result
  })
  secret_string_wo_version = 1
}

#
# 테스트 계정(desk · vet)의 비밀번호. was 가 시작할 때 이 값으로 없는 계정을 만든다 (SEED_PASSWORD)
#
ephemeral "random_password" "seed" {
  length  = 20
  special = false
}

resource "aws_secretsmanager_secret" "seed" {
  name        = "${local.namespace}/was-seed"
  description = "Password of the test accounts for was"

  recovery_window_in_days = 0

  tags = {
    Name = "${local.namespace}/was-seed"
  }
}

resource "aws_secretsmanager_secret_version" "seed" {
  secret_id = aws_secretsmanager_secret.seed.id

  secret_string_wo = jsonencode({
    password = ephemeral.random_password.seed.result
  })
  secret_string_wo_version = 1
}
