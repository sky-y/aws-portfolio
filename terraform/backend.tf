terraform {
  backend "s3" {
    # bucketはbootstrap/で作成したもの。backendブロックでは変数を使えないため、直接書く
    bucket       = "aws-portfolio-tfstate-d5a1627ff49db8571625472dda"
    key          = "main/terraform.tfstate"
    region       = "ap-northeast-1"
    use_lockfile = true
  }
}
