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

data "aws_iam_policy" "runner_parameter_access" {
  name = "CeCiRunnerParameterAccess"
}

data "aws_iam_policy" "runner_own_parameters_only" {
  name = "CeCiRunnerOwnParametersOnly"
}

locals {
  # Attached via runner_iam_role_managed_policy_arns in main.tf.
  # Library builders log in to conan and record build history from the instance role.
  builder_policies = [
    data.aws_iam_policy.update_library_build_history.arn,
    data.aws_iam_policy.access_ce_params.arn,
    data.aws_iam_policy.read_s3_minimal.arn,
    "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore",
    data.aws_iam_policy.runner_parameter_access.arn,
  ]
  # Everything else builds compilers with credentials the job gets from GitHub, so the role
  # needs none of that. AmazonSSMManagedInstanceCore allows ssm:GetParameter on "*", hence
  # the explicit deny policy rather than just leaving the allows off.
  runner_policies = [
    data.aws_iam_policy.read_s3_minimal.arn,
    "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore",
    data.aws_iam_policy.runner_own_parameters_only.arn,
  ]
}
