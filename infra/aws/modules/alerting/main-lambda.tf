#================================================
# aws/modules/alerting/main-lambda.tf
# 알람과 RDS 이벤트를 받아 Slack 으로 보내는 함수
#================================================

resource "aws_iam_role" "slack" {
  name = "${local.namespace}-iamrole-alarm-slack"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })

  tags = {
    Name = "${local.namespace}-iamrole-alarm-slack"
  }
}

# Slack 시크릿 하나 읽기 + 자기 로그 쓰기만 허용
resource "aws_iam_role_policy" "slack" {
  name = "alarm-slack"
  role = aws_iam_role.slack.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect   = "Allow"
        Action   = "secretsmanager:GetSecretValue"
        Resource = local.slack_secret_arn
      },
      {
        Effect   = "Allow"
        Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "${aws_cloudwatch_log_group.slack.arn}:*"
      },
    ]
  })
}

resource "aws_cloudwatch_log_group" "slack" {
  name              = "/aws/lambda/${local.function_name}"
  retention_in_days = 14
}

resource "aws_lambda_function" "slack" {
  function_name = local.function_name
  description   = "CloudWatch alarms and RDS events to Slack"
  role          = aws_iam_role.slack.arn

  filename         = data.archive_file.slack.output_path
  source_code_hash = data.archive_file.slack.output_base64sha256
  handler          = "slack.handler"
  runtime          = "python3.13"
  architectures    = ["arm64"]
  timeout          = 15

  environment {
    variables = {
      SLACK_SECRET_NAME = var.slack_secret_name
    }
  }

  depends_on = [aws_iam_role_policy.slack]

  tags = {
    Name = local.function_name
  }
}

# 우리 프로젝트 이름으로 시작하는 알람만 이 함수를 부를 수 있다
resource "aws_lambda_permission" "alarm" {
  statement_id   = "cloudwatch-alarm"
  action         = "lambda:InvokeFunction"
  function_name  = aws_lambda_function.slack.function_name
  principal      = "lambda.alarms.cloudwatch.amazonaws.com"
  source_account = local.account_id
  source_arn     = "arn:aws:cloudwatch:${local.region}:${local.account_id}:alarm:${local.namespace}-*"
}
