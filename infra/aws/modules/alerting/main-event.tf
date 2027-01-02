#================================================
# aws/modules/alerting/main-event.tf
# RDS 이벤트(꺼짐 · 삭제 · 전환 등) → EventBridge → Lambda → Slack. 지표를 기다리지 않고 바로 알린다
#================================================

resource "aws_cloudwatch_event_rule" "rds" {
  name        = "${local.namespace}-rds-event"
  description = "RDS instance events to Slack"

  event_pattern = jsonencode({
    source      = ["aws.rds"]
    detail-type = ["RDS DB Instance Event"]
    detail = {
      SourceIdentifier = [var.rds_identifier]
      EventCategories  = local.rds_event_categories
    }
  })

  tags = {
    Name = "${local.namespace}-rds-event"
  }
}

resource "aws_cloudwatch_event_target" "rds" {
  rule = aws_cloudwatch_event_rule.rds.name
  arn  = aws_lambda_function.slack.arn
}

resource "aws_lambda_permission" "rds_event" {
  statement_id  = "rds-event"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.slack.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.rds.arn
}
