terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

# 1. SOC 2 CONTROL (CC6.1): Strict Password Policy for All Users
resource "aws_iam_account_password_policy" "soc2_password_policy" {
  minimum_password_length        = 14
  require_lowercase_characters   = true
  require_numbers                = true
  require_uppercase_characters   = true
  require_symbols                = true
  allow_users_to_change_password = true
  max_password_age               = 90
  password_reuse_prevention      = 24
}

# 2. SOC 2 CONTROL (CC6.3): Least-Privilege Vanta/GRC Auditor Role
resource "aws_iam_role" "grc_auditor_role" {
  name = "vanta-soc2-auditor-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Purpose    = "Vanta-GRC-Continuous-Monitoring"
    Compliance = "SOC2"
  }
}

resource "aws_iam_role_policy_attachment" "auditor_readonly" {
  role       = aws_iam_role.grc_auditor_role.name
  policy_arn = "arn:aws:iam::aws:policy/SecurityAudit"
}



# 3. SOC 2 CONTROL (CC6.1 & CC6.2): Least-Privilege Developer Role with MFA Required
resource "aws_iam_role" "developer_role" {
  name = "soc2-developer-readonly-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::641334488979:root"
        }
        Condition = {
          Bool = {
            "aws:MultiFactorAuthPresent" = "true"
          }
        }
      }
    ]
  })

  tags = {
    Team       = "Engineering"
    Compliance = "SOC2"
  }
}

# 4. SOC 2 CONTROL (CC6.3): Custom Least-Privilege Read-Only Policy
resource "aws_iam_role_policy" "developers_scoped_readonly" {
  name = "soc2-developer-scoped-readonly"
  role = aws_iam_role.developer_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowScopedReadOnlyInspection"
        Effect = "Allow"
        Action = [
          "ec2:Describe*",
          "cloudwatch:Get*",
          "cloudwatch:List*",
          "logs:Describe*",
          "logs:Get*"
        ]
        Resource = "*"
      }
    ]
  })
}
