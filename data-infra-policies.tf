# Look up IAM policies from infra by their stable names
# These policies are defined in repo compiler-explorer/infra in terraform/security.tf

data "aws_iam_policy" "update_library_build_history" {
  name = "UpdateLibraryBuildHistory"
}

data "aws_iam_policy" "access_ce_params" {
  name = "AccessCeParams"
}

data "aws_iam_policy" "read_s3_minimal" {
  name = "ReadS3Minimal"
}

# AmazonSSMManagedInstanceCore allows ssm:GetParameter on "*". Runners only need /compiler-explorer/* (AccessCeParams)
# and their own runner config, which the module grants separately, so deny the parameters that hold admin credentials.
resource "aws_iam_policy" "runner_deny_admin_params" {
  name        = "CeCiRunnerDenyAdminParams"
  description = "Stops CI runners reading admin parameters and secrets"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "NoAdminParameters"
        Effect = "Deny"
        Action = ["ssm:GetParameter*"]
        Resource = [
          "arn:aws:ssm:*:*:parameter/admin",
          "arn:aws:ssm:*:*:parameter/admin/*",
          "arn:aws:ssm:*:*:parameter/ce",
          "arn:aws:ssm:*:*:parameter/ce/*",
          "arn:aws:ssm:*:*:parameter/ce-hub-bot-priv-key",
        ]
      },
      {
        Sid      = "NoSecrets"
        Effect   = "Deny"
        Action   = ["secretsmanager:GetSecretValue"]
        Resource = "*"
      },
    ]
  })
}

locals {
  # Attached via runner_iam_role_managed_policy_arns in main.tf
  policies = [
    data.aws_iam_policy.update_library_build_history.arn,
    data.aws_iam_policy.access_ce_params.arn,
    data.aws_iam_policy.read_s3_minimal.arn,
    "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore",
  ]
}

# Attached here rather than through local.policies: the module sizes its attachments with
# count = length(runner_iam_role_managed_policy_arns), and a policy ARN that this configuration
# creates is unknown until apply, so it can't go in that list.
resource "aws_iam_role_policy_attachment" "runner_deny_admin_params" {
  for_each   = local.multi_runner_config_base
  role       = module.multi-runner.runners_map[each.key].role_runner.name
  policy_arn = aws_iam_policy.runner_deny_admin_params.arn
}
