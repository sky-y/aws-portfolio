# EC2がこのRoleを引き受けることを許可する（信頼ポリシー）
data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "app" {
  name               = "aws-portfolio-app"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
}

# Session Managerでの接続に必要な権限
resource "aws_iam_role_policy_attachment" "app_ssm" {
  role       = aws_iam_role.app.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# EC2にRoleを渡すための入れ物
resource "aws_iam_instance_profile" "app" {
  name = "aws-portfolio-app"
  role = aws_iam_role.app.name
}
