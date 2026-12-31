# 環境の全削除と再構築

`terraform/` で管理するAWS環境をすべて削除する手順と、後から作り直す手順。どちらも手元のPCで実行する。

パスワードなどの秘密情報を控えておく必要はない。再構築のたびに新しい値を生成する。

## 削除しても残るもの

- Terraform stateを置くS3 bucket（`terraform/bootstrap/`）。ほぼ無料であり、再構築にも使うため削除しない
- 手元のPCにある `terraform/bootstrap/terraform.tfstate`。Gitの管理対象ではないため、消さないように注意する
- IAM Identity CenterとAWS Budgetsの設定

## 削除すると失うもの

- RDSのデータ。最終スナップショットは作成しない。`/articles` の記事は、再構築時に `db:seed` で登録し直す
- EC2にinstallしたRubyとRails、環境変数のファイル
- Hosted Zoneのname server。再構築すると別の値になる

## 全削除

### 1. NSレコードを削除する

XServer Domainの `solarsolfa.net` のDNSレコード設定で、ホスト名が `aws-portfolio`、種別が `NS` の4件を削除する。ほかのレコードと、ドメイン全体のネームサーバー設定は変更しない。

Hosted Zoneより先に削除する。NSレコードだけが残ると、第三者がこのサブドメインを乗っ取るおそれがある。

次のコマンドが何も表示しなければ、XServer Domain側の削除は済んでいる。

```bash
dig +norecurse +noall +authority +answer NS aws-portfolio.solarsolfa.net @ns1.xdomain.ne.jp | grep awsdns
```

### 2. AWS環境を削除する

```bash
cd terraform
export AWS_PROFILE=portfolio-admin
export AWS_REGION=ap-northeast-1
aws sso login
terraform destroy
```

NAT GatewayとALBがない状態では、`Plan: 0 to add, 0 to change, 38 to destroy.` と表示される。内容を確認してから `yes` を入力する。

RDSが停止中であることを理由に削除が失敗した場合は、RDSを起動してから再び実行する。途中まで削除された状態からでも、続きを削除できる。

```bash
aws rds start-db-instance --db-instance-identifier aws-portfolio
aws rds wait db-instance-available --db-instance-identifier aws-portfolio
terraform destroy
```

### 3. 削除を確認する

```bash
terraform state list
aws ec2 describe-instances --filters Name=instance-state-name,Values=pending,running,stopping,stopped --query 'length(Reservations)'
aws ec2 describe-volumes --query 'length(Volumes)'
aws ec2 describe-nat-gateways --filter Name=state,Values=pending,available --query 'length(NatGateways)'
aws ec2 describe-addresses --query 'length(Addresses)'
aws elbv2 describe-load-balancers --query 'length(LoadBalancers)'
aws rds describe-db-instances --query 'length(DBInstances)'
aws secretsmanager list-secrets --query 'length(SecretList)'
aws route53 list-hosted-zones --query 'length(HostedZones)'
```

`terraform state list` が何も表示せず、ほかがすべて `0` なら、課金対象は残っていない。

## 再構築

### 1. Hosted Zoneだけを作成する

証明書の発行にはサブドメインの委任が必要なため、Hosted Zoneを先に作成する。

```bash
cd terraform
export AWS_PROFILE=portfolio-admin
export AWS_REGION=ap-northeast-1
aws sso login
terraform init
terraform apply -target=aws_route53_zone.main
terraform state show aws_route53_zone.main
```

`-target` を使ったことへの警告が表示されるが、残りは手順3で作成するため問題ない。

### 2. NSレコードを登録する

`name_servers` に表示された4つの値を、XServer Domainの `solarsolfa.net` のDNSレコード設定に1件ずつ追加する。

| ホスト名 | 種別 | 内容 |
| --- | --- | --- |
| `aws-portfolio` | `NS` | `name_servers` の値 |

以前の値は使えない。古いNSレコードが残っていれば削除する。

次のコマンドで、登録した4つの値が表示されるまで待つ。

```bash
dig +short NS aws-portfolio.solarsolfa.net @1.1.1.1
```

### 3. 残りの環境を作成する

[Railsの手動deploy](deployment.md) の手順1から進める。手順1の `terraform apply -var enable_nat=true` で、残りのresourceとNAT Gatewayがまとめて作成される。

証明書の発行を待つ間、applyは `aws_acm_certificate_validation.app` で止まる。時間切れになった場合は、NSレコードを確認してから同じコマンドを再び実行する。

### 4. Railsをdeployして公開する

[Railsの手動deploy](deployment.md) の手順2〜7を行う。最後に次のURLを開き、記事のJSONが表示されることを確認する。

```text
https://aws-portfolio.solarsolfa.net/articles
```

表示できず、名前解決に失敗する場合は、手元のDNSに古い結果が残っている可能性がある。ブラウザのセキュアDNSで1.1.1.1を使うと、切り分けられる。
