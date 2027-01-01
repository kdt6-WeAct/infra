#================================================
# aws/modules/database/outputs.tf
#================================================

output "rds" {
  value = {
    identifier = aws_db_instance.this.identifier
    endpoint   = aws_db_instance.this.address
    port       = aws_db_instance.this.port
    db_name    = aws_db_instance.this.db_name
    username   = aws_db_instance.this.username

    # 관리자 계정. 앱 계정을 만드는 Job 이 쓴다 (RDS 가 비밀번호를 주기적으로 바꾼다)
    master_user_secret_arn = aws_db_instance.this.master_user_secret[0].secret_arn

    # 앱 계정. was 가 External Secrets 로 받아 쓴다
    app_secret_arn = aws_secretsmanager_secret.app.arn

    security_group_id = aws_security_group.this.id
  }
}
