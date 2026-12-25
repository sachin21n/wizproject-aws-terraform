# IAM Role for MongoDB EC2
resource "aws_iam_role" "mongodb_backup_role" {
  name = "wiz-mongodb-backup-role-terraform"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

# Attach Amazon S3 Full Access
resource "aws_iam_role_policy_attachment" "mongodb_s3_full_access" {
  role       = aws_iam_role.mongodb_backup_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonS3FullAccess"
}

# Attach Amazon EC2 Full Access
resource "aws_iam_role_policy_attachment" "mongodb_ec2_full_access" {
  role       = aws_iam_role.mongodb_backup_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2FullAccess"
}

# IAM Instance Profile for MongoDB EC2
resource "aws_iam_instance_profile" "mongodb_backup_profile" {
  name = "wiz-mongodb-backup-profile-terraform"
  role = aws_iam_role.mongodb_backup_role.name
}
