#================================================
# aws/global/main-iam.tf
#================================================

resource "aws_iam_role" "this" {
  for_each = local.iamrole

  name = "${local.namespace}-iamrole-${each.key}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Action = "sts:AssumeRoleWithWebIdentity"
      Effect = "Allow"

      Principal = {
        Federated = aws_iam_openid_connect_provider.this.arn
      }

      # 와일드카드 없이 목록 중 하나와 정확히 일치할 때만 허용
      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = each.value.aud
          "token.actions.githubusercontent.com:sub" = each.value.sub
        }
      }
    }]
  })

  tags = {
    Name = "${local.namespace}-iamrole-${each.key}"
  }
}

resource "aws_iam_role_policy_attachment" "this" {
  for_each = { for name, role in local.iamrole : name => role if role.policy_arn != null }

  role       = aws_iam_role.this[each.key].name
  policy_arn = each.value.policy_arn
}

#
# ECR 푸시 (workload 레포): web · was 저장소에만 이미지를 올릴 수 있다
#
data "aws_iam_policy_document" "ecr_push" {
  # 로그인 토큰은 저장소 단위로 제한할 수 없다
  statement {
    sid       = "Login"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  statement {
    sid = "PushImages"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:BatchGetImage",
      "ecr:CompleteLayerUpload",
      "ecr:DescribeImages",
      "ecr:GetDownloadUrlForLayer",
      "ecr:InitiateLayerUpload",
      "ecr:PutImage",
      "ecr:UploadLayerPart",
    ]
    resources = local.ecr_repository_arns
  }
}

resource "aws_iam_role_policy" "ecr_push" {
  name   = "ecr-push"
  role   = aws_iam_role.this["gha-ecr-push"].id
  policy = data.aws_iam_policy_document.ecr_push.json
}
