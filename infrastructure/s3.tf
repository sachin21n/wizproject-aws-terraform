# S3 Bucket for MongoDB Backups
resource "aws_s3_bucket" "mongodb_backups" {
  bucket = "wiz-tasky-mongodb-backups-sachin-070399471020"

  tags = {
    Name        = "wiz-tasky-mongodb-backups"
    Environment = "Wiz-Technical-Exercise"
  }
}

# Enable Server-Side Encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "mongodb_backups" {
  bucket = aws_s3_bucket.mongodb_backups.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }

    bucket_key_enabled = true
  }
}

# Block All Public Access
resource "aws_s3_bucket_public_access_block" "mongodb_backups" {
  bucket = aws_s3_bucket.mongodb_backups.id

  block_public_acls       = true
  ignore_public_acls      = true
  block_public_policy     = true
  restrict_public_buckets = true
}
