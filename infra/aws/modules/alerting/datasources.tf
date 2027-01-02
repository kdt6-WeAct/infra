#================================================
# aws/modules/alerting/datasources.tf
#================================================

data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

data "archive_file" "slack" {
  type        = "zip"
  source_file = "${path.module}/src/slack.py"
  output_path = "${path.root}/.terraform/alarm-slack.zip"
}
