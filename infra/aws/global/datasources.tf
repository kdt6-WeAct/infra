#================================================
# aws/global/datasources.tf
#================================================

data "aws_caller_identity" "current" {}

data "aws_iam_policy" "readonly_access" {
  name = "ReadOnlyAccess"
}

data "aws_iam_policy" "admin_access" {
  name = "AdministratorAccess"
}
