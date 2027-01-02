#================================================
# aws/modules/alerting/locals.tf
# 알람 기준은 여기에서만 바꾼다
#================================================

locals {
  namespace = var.namespace

  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.region

  function_name = "${local.namespace}-alarm-slack"

  # Secrets Manager 는 이름 뒤에 임의의 6글자를 붙인다
  slack_secret_arn = "arn:aws:secretsmanager:${local.region}:${local.account_id}:secret:${var.slack_secret_name}-??????"

  # RDS 알람. period 초마다 보고, periods 번 연속이면 울린다
  #   missing: 값이 안 들어올 때. DB 가 꺼지면 값이 끊기므로 no-data 만 breaching(장애)으로 본다
  rds_alarms = {
    # 5분 간격이면 8분 멈췄다 돌아온 것을 놓친다 (2027-01-02 DB 교체 때 확인). 1분 간격으로 본다
    no-data = {
      description = "DB 에서 지표가 들어오지 않습니다. DB 가 멈췄는지 확인하세요."
      metric      = "CPUUtilization"
      statistic   = "SampleCount"
      operator    = "LessThanThreshold"
      threshold   = 1
      period      = 60
      periods     = 3
      missing     = "breaching"
    }

    cpu = {
      description = "DB CPU 가 10분 넘게 80% 를 넘었습니다. 느린 쿼리를 확인하세요."
      metric      = "CPUUtilization"
      statistic   = "Average"
      operator    = "GreaterThanThreshold"
      threshold   = 80
      period      = 300
      periods     = 2
      missing     = "missing"
    }

    # 디스크 20GB. 자동 확장은 남은 공간이 10%(2GB) 아래일 때 시작하므로 그 전에 알린다
    storage = {
      description = "DB 저장 공간이 3GB 도 남지 않았습니다. 자동 확장이 되는지 확인하세요."
      metric      = "FreeStorageSpace"
      statistic   = "Minimum"
      operator    = "LessThanThreshold"
      threshold   = 3 * 1024 * 1024 * 1024
      period      = 300
      periods     = 1
      missing     = "missing"
    }

    # 평소 약 12개. 메모리 2GB(db.t4g.small)의 기본 최대치는 약 150개
    connections = {
      description = "DB 연결이 100개를 넘었습니다. 한도에 닿으면 새 접속이 실패합니다."
      metric      = "DatabaseConnections"
      statistic   = "Maximum"
      operator    = "GreaterThanThreshold"
      threshold   = 100
      period      = 300
      periods     = 1
      missing     = "missing"
    }
  }

  # Slack 으로 보낼 RDS 이벤트 종류
  rds_event_categories = [
    "availability", # 꺼짐 · 다시 켜짐
    "creation",
    "deletion",
    "failover", # 대기 DB 로 전환
    "failure",
    "low storage",
  ]
}
