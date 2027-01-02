#================================================
# aws/modules/database/locals.tf
#================================================

locals {
  namespace = var.namespace

  rds = merge(var.rds, {
    name = "main"

    engine           = "mysql"
    port             = 3306
    storage_type     = "gp3"
    parameter_family = "mysql${join(".", slice(split(".", var.rds.engine_version), 0, 2))}"

    # 로그는 CloudWatch Logs 로 보낸다 (장애 분석 · 성능 테스트 병목 확인용)
    cloudwatch_logs_exports = ["error", "slowquery"]
  })

  # 파라미터 그룹
  #   - 한글 · 이모지 저장을 위해 utf8mb4
  #   - 시간대는 서울
  #   - binlog_format=ROW : Azure MySQL 로 복제(Data-in replication)할 때 필요
  #   - slow_query_log    : 성능 테스트 때 느린 쿼리 확인
  parameters = {
    character_set_server = "utf8mb4"
    collation_server     = "utf8mb4_0900_ai_ci"
    time_zone            = "Asia/Seoul"
    binlog_format        = "ROW"
    slow_query_log       = "1"
    long_query_time      = "1"
  }

  # Azure MySQL 복제에 필요한 값. 재부팅해야 적용되는 정적 파라미터라 따로 둔다
  #   - lower_case_table_names : Azure 와 같은 1. RDS 를 만든 뒤에는 바꿀 수 없다
  #   - gtid-mode              : 거래마다 번호를 붙여 어디까지 복제했는지 확인
  static_parameters = {
    lower_case_table_names   = "1"
    gtid-mode                = "ON"
    enforce_gtid_consistency = "ON"
  }
}
