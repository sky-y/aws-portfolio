# 本体のTerraform stateを置くS3 bucket。
# この構成自身のstateはlocalに置く（bucketを作る前にはS3 backendを使えないため）。

resource "aws_s3_bucket" "tfstate" {
  # bucket名は全AWSで一意である必要があるため、末尾はproviderに生成させる
  bucket_prefix = "aws-portfolio-tfstate-"

  lifecycle {
    prevent_destroy = true
  }
}

# stateが壊れたときに、前のversionへ戻せるようにする
resource "aws_s3_bucket_versioning" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id

  versioning_configuration {
    status = "Enabled"
  }
}

# stateには機密情報が含まれることがあるため、公開設定をすべて禁止する
resource "aws_s3_bucket_public_access_block" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
