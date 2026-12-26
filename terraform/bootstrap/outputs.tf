output "tfstate_bucket_name" {
  description = "本体のbackend設定に書くbucket名"
  value       = aws_s3_bucket.tfstate.bucket
}
