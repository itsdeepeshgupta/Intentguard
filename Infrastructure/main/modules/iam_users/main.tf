# IAM users onboarded through ServiceNow ("IAM User Onboarding"), each in exactly ONE of the groups defined here.
# The agent only ever adds one line to var.users. It never creates access keys, console passwords or policies:
# what a user may do comes only from the managed policies attached to its group.

resource "aws_iam_group" "group" {
  for_each = var.groups

  name = each.key
  path = var.path
}

resource "aws_iam_group_policy_attachment" "policy" {
  for_each = { for pair in flatten([
    for group, arns in var.groups : [for arn in arns : { key = "${group}|${arn}", group = group, arn = arn }]
  ]) : pair.key => pair }

  group      = aws_iam_group.group[each.value.group].name
  policy_arn = each.value.arn
}

resource "aws_iam_user" "user" {
  for_each = var.users

  name          = each.key
  path          = var.path
  force_destroy = true
  tags          = merge(var.tags, { OnboardedBy = "IntentGuard" })
}

resource "aws_iam_user_group_membership" "user" {
  for_each = var.users

  user   = aws_iam_user.user[each.key].name
  groups = [aws_iam_group.group[each.value.group].name]
}
