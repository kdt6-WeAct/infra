#================================================
# aws/global/locals.tf
#================================================

locals {
  org       = "kdt6"
  project   = "weact"
  namespace = "${local.org}-${local.project}"
  region    = "ap-northeast-2"

  github = {
    owner    = "kdt6-WeAct"
    owner_id = "364319459"
    # 레포 이름 변경(new-infra → infra) 동안 두 이름을 모두 허용한다
    # TODO: 변경이 끝나면 new-infra 를 지우고 다시 apply 한다
    repos   = ["infra", "new-infra"]
    repo_id = "1505082679"
  }

  # 2026-07-15 이후 저장소는 토큰 sub가 불변 형식(이름@ID)이다
  #   예) repo:kdt6-WeAct@364319459/infra@1505082679:ref:refs/heads/main
  #   레포 이름을 바꾸기 전에 repos 에 새 이름을 넣고 global 을 먼저 apply 해야 한다
  sub_prefixes = [
    for repo in local.github.repos :
    "repo:${local.github.owner}@${local.github.owner_id}/${repo}@${local.github.repo_id}"
  ]

  # 앱 레포. main 에 병합될 때만 이미지를 올릴 수 있다
  workload_sub = "repo:${local.github.owner}@${local.github.owner_id}/workload@1489315922:ref:refs/heads/main"

  # shared 가 만드는 ECR 저장소 ({namespace}-ecr-{이름})
  ecr_repository_arns = [
    for app in ["web", "was"] :
    "arn:aws:ecr:${local.region}:${data.aws_caller_identity.current.account_id}:repository/${local.namespace}-ecr-${app}"
  ]

  # 같은 URL의 OIDC provider는 계정에 하나만 만들 수 있다
  iamoidcp = {
    name = "github-actions"

    url             = "https://token.actions.githubusercontent.com"
    client_id_list  = ["sts.amazonaws.com"]
    thumbprint_list = ["ffffffffffffffffffffffffffffffffffffffff"]
  }

  # 역할 3개: 누가 받을 수 있나(sub) + 무엇을 할 수 있나(policy)
  iamrole = {
    # dev → main PR 의 plan: PR에서 받을 수 있지만 읽기만 가능
    gha-plan = {
      aud        = "sts.amazonaws.com"
      sub        = [for prefix in local.sub_prefixes : "${prefix}:pull_request"]
      policy_arn = data.aws_iam_policy.readonly_access.arn
    }

    # main 병합 후 apply: main 브랜치에서만 받을 수 있음
    gha-apply = {
      aud        = "sts.amazonaws.com"
      sub        = [for prefix in local.sub_prefixes : "${prefix}:ref:refs/heads/main"]
      policy_arn = data.aws_iam_policy.admin_access.arn
    }

    # workload main 병합 후 이미지 푸시: 관리형 정책 대신 main-iam.tf 의 ecr_push 정책만 붙인다
    gha-ecr-push = {
      aud        = "sts.amazonaws.com"
      sub        = [local.workload_sub]
      policy_arn = null
    }
  }
}
