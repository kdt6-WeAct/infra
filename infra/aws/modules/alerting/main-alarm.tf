#================================================
# aws/modules/alerting/main-alarm.tf
# CloudWatch 알람 → Lambda → Slack. EKS 밖에 있어서 클러스터가 멈춰도 알림이 온다
#================================================

resource "aws_cloudwatch_metric_alarm" "rds" {
  for_each = local.rds_alarms

  alarm_name        = "${local.namespace}-rds-${each.key}"
  alarm_description = each.value.description

  namespace   = "AWS/RDS"
  metric_name = each.value.metric
  dimensions  = { DBInstanceIdentifier = var.rds_identifier }

  statistic           = each.value.statistic
  comparison_operator = each.value.operator
  threshold           = each.value.threshold
  period              = each.value.period
  evaluation_periods  = each.value.periods
  treat_missing_data  = each.value.missing

  alarm_actions = [aws_lambda_function.slack.arn]
  ok_actions    = [aws_lambda_function.slack.arn]

  tags = {
    Name = "${local.namespace}-rds-${each.key}"
  }
}

# 앱이 낸 5XX 와 ALB 가 낸 5XX(대상 파드 없음 등)를 더한다. 오류가 없으면 값이 안 들어온다
resource "aws_cloudwatch_metric_alarm" "alb_5xx" {
  for_each = var.albs

  alarm_name        = "${local.namespace}-alb-${each.key}-5xx"
  alarm_description = "${each.key} 에서 5분 동안 5XX 오류가 10번 넘게 났습니다."

  comparison_operator = "GreaterThanThreshold"
  threshold           = 10
  evaluation_periods  = 1
  treat_missing_data  = "notBreaching"

  metric_query {
    id          = "total"
    expression  = "FILL(target, 0) + FILL(elb, 0)"
    label       = "5XX"
    return_data = true
  }

  dynamic "metric_query" {
    for_each = {
      target = "HTTPCode_Target_5XX_Count"
      elb    = "HTTPCode_ELB_5XX_Count"
    }

    content {
      id = metric_query.key

      metric {
        namespace   = "AWS/ApplicationELB"
        metric_name = metric_query.value
        dimensions  = { LoadBalancer = each.value }
        stat        = "Sum"
        period      = 300
      }
    }
  }

  alarm_actions = [aws_lambda_function.slack.arn]
  ok_actions    = [aws_lambda_function.slack.arn]

  tags = {
    Name = "${local.namespace}-alb-${each.key}-5xx"
  }
}
