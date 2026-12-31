# AWS Portfolio

## Overview

このプロジェクトは、AWS上にWebアプリケーション用インフラを構築することを題材としたポートフォリオである。

主な目的は、インフラ・クラウド技術の学習と実践であり、アプリケーション開発自体は主目的ではない。

ALB、EC2、RDS for MySQLを用いたWebアプリケーション構成をTerraformで構築し、Rails APIをHTTPSで公開した。

- `https://aws-portfolio.solarsolfa.net/up`: Railsのhealth check
- `https://aws-portfolio.solarsolfa.net/articles`: RDSに保存した記事をJSONで返すAPI

動作を確認した後、費用を最小限にするためAWS環境は削除した。現在、上記のURLにはアクセスできないが、[手順書](./docs/rebuild.md) に従って再構築できる。以下は、公開中に取得した画面である。

![ブラウザで/articlesを開き、RDSの記事がJSONで返った画面](./docs/screenshots/browser-articles.png)

| ブラウザからのHTTPS接続 | ALBのhealth check |
| --- | --- |
| ![ブラウザで/upを開き、接続が保護されていることを示す画面](./docs/screenshots/browser-up.png) | ![Target GroupでEC2がHealthyになっている画面](./docs/screenshots/target-group-healthy.png) |

## What This Project Demonstrates

- AWSの設計と構築: Public / Private Subnet、Route Table、Security Groupを組み合わせ、InternetからRDSまでの通信経路を必要なものだけに絞った
- TerraformによるIaC: Management Consoleで手動構築せず、最初からTerraformで構築した。stateとそのロックはS3で管理する
- Security: SSHのportを開けずにEC2を管理する。パスワードはリポジトリとTerraform stateに残さない
- 費用を意識した運用: 常時必要ではないNAT GatewayとALBを、変数で作成・削除できるようにした
- トレードオフの説明: 採用しなかった案とその理由をADRに記録した
- AIの利用範囲の管理: 人間が判断・実行することと、AIに任せることを分けた

## Architecture

![Architecture](./docs/architecture/aws-architecture.png)

AWSの基本的なネットワーク構成と各サービスの役割を理解するため、
Application Load Balancer (ALB)、EC2、RDSを用いたWebアプリケーション構成を採用する。

主な設計方針は以下の通りである。

- VPC内に2つのAvailability Zoneを用意し、それぞれにPublic、Application、Database用のSubnetを配置する
- ALBは2つのPublic Subnetを使用する
- 冗長化そのものを目的としないため、EC2とRDSは1つのAvailability Zoneにのみ配置する
- EC2はPrivate Subnetに配置し、Internetから直接アクセスさせない
- InternetからALBまではHTTPS、ALBからRails/PumaまではHTTPを使用する
- RDS for MySQLはPrivate Subnetに配置し、EC2からのみ接続する
- Security Group間の参照により、ALB → EC2 → RDSの通信経路を制限する
- Private SubnetからInternetへの通信が必要な場合のみNAT Gatewayを作成し、不要時は削除する

可用性を最大化した本番構成を再現することよりも、
VPC、Subnet、Route Table、Security Group、ALB、EC2、RDSなどの基本要素と、
それらの通信経路を理解することを優先する。

構成図の編集用ファイルは [`docs/architecture/aws-architecture.drawio`](./docs/architecture/aws-architecture.drawio) に配置している。

### Scope

#### In Scope

- Rails API
- EC2
- RDS for MySQL
- ALB
- VPC / Subnet / Route Table / Security Group
- Route 53 / ACM
- Systems Manager Session Manager
- Terraform
- Terraform stateのS3管理
- 手動デプロイ

#### Out of Scope

- Docker / ECS
- CI/CDによる自動デプロイ
- 本格的なObservability
- 高可用性を目的としたEC2冗長化

これらは [Future Work](#future-work) で扱う。

### Technical Stack

#### Application

- Ruby
- Ruby on Rails
- MySQL

#### Infrastructure

- AWS
- Ubuntu LTS

#### Infrastructure as Code

- Terraform

#### Development

- Git
- GitHub

## Key Design Decisions

| 判断 | 理由 |
| --- | --- |
| Application frameworkはRuby on Rails | 既存の知識を使い、インフラの学習に集中するため |
| OSはUbuntu LTS | 既存の運用経験を活用するため |
| DatabaseはRDS for MySQL | マネージドDBを含む典型的なAWS構成を学ぶため |
| EC2はPrivate Subnetに配置 | Internetから直接アクセスさせず、入口をALBに限定するため |
| ALBだけを2つのAvailability Zoneに配置 | ALBには2つ以上のAvailability Zoneが必要なため。EC2とRDSは冗長化を目的とせず、1台ずつとする |
| ALBからPumaまではHTTP（8080番） | TLSの終端と証明書の管理をALBとACMにまとめるため。この区間はVPC内の通信で、暗号化されない |

次の判断は、比較した案と理由をADRに記録している。

- [ADR-0001: EC2管理はSession Managerのみとし、NAT Gatewayは作業時のみ作成する](./docs/adr/0001-ec2-management-access-without-permanent-nat.md)
- [ADR-0002: Terraform stateはS3に置き、S3 native lockingで排他制御する](./docs/adr/0002-terraform-state-in-s3-with-native-locking.md)
- [ADR-0003: AWSの操作にはIAM Identity Centerを使う](./docs/adr/0003-iam-identity-center-for-aws-access.md)
- [ADR-0004: RDSの管理パスワードはSecrets Managerで管理し、Railsは専用ユーザーで接続する](./docs/adr/0004-rds-managed-password-and-app-user.md)
- [ADR-0005: 環境は必要なときだけ公開し、ALBは変数で作成・削除する](./docs/adr/0005-run-environment-on-demand.md)
- [ADR-0006: 動作確認後はAWS環境をすべて削除し、必要なときに再構築する](./docs/adr/0006-destroy-environment-after-verification.md)

## Security

- Network: EC2とRDSはPrivate Subnetに置き、Public IPを付けない
- Security Group: 受信は、InternetからALBへの443番、ALBからEC2への8080番、EC2からRDSへの3306番だけを許可する。ALB以降はIPアドレスではなくSecurity Groupを参照して相手を限定する
- TLS: ACMの証明書をALBに設定し、TLS 1.2と1.3だけを受け付ける
- EC2の管理: Session Managerを使い、SSHのportを開けない。Instance MetadataへのアクセスはIMDSv2だけを許可する
- IAM: EC2のRoleには、Session Managerに必要な `AmazonSSMManagedInstanceCore` だけを付ける。AWSの操作にはIAM Identity Centerの一時的な認証情報を使い、IAMユーザーのアクセスキーは作らない
- 秘密情報: RDSの管理ユーザーのパスワードはRDSが生成し、Secrets Managerで管理する。Railsが使うパスワードはEC2の中で生成する。どちらもリポジトリとTerraform stateには残らない
- Databaseの権限: Railsは管理ユーザーではなく、`app_production` だけを操作できる専用ユーザーで接続する
- 暗号化: EC2とRDSのストレージを暗号化する

次の点は改善の余地がある。

- 構築作業には `AdministratorAccess` を使っている。必要な権限への絞り込みは行っていない
- EC2からの送信はすべて許可している

## Cost

東京リージョンの2026年12月時点の単価をもとにした概算で、通信量に応じた料金と税は含まない。

| リソース | 動かし続けた場合（月） | 残したまま費用を抑える場合 |
| --- | --- | --- |
| EC2（t3.small、gp3 20GB） | 約22ドル | 停止する。ストレージの約2ドルが残る |
| RDS（db.t4g.micro、gp3 20GB） | 約21ドル | 停止する。ストレージの約3ドルが残る |
| ALB（Public IPv4アドレス2個を含む） | 約25ドル | 削除する |
| NAT Gateway（Elastic IPを含む） | 約49ドル | 削除する |
| Hosted Zone、Secrets Manager | 約1ドル | 残す |

すべて動かし続けると月に約118ドルかかる。右の列のように停止・削除すれば、約6ドルまで下がる。

現在は環境を使う予定がないため、Terraform stateを置くS3 bucketだけを残し、ほかはすべて削除している。費用はほぼかからない（[ADR-0006](./docs/adr/0006-destroy-environment-after-verification.md)）。

- NAT Gatewayは、EC2で作業するときだけ `enable_nat` で作成する。Railsの応答には使わないため、公開中も不要である
- ALBは停止できないため、公開するときだけ `enable_alb` で作成する。証明書とHosted Zoneを残しておけば、再び公開するときにDNSの登録をやり直す必要はない
- AWS Budgetsで月30ドルの予算を設定している

## Running and Deployment

### Prerequisites

- Terraform 1.11以上
- AWS CLIとSession Manager plugin
- AWSのprofile（手順では `portfolio-admin` という名前を使う）
- 委任に使うドメイン

このリポジトリのbucket名とドメイン名は、作者の環境のものである。別の環境で使う場合は、`terraform/backend.tf` と `terraform/dns.tf` の値を変更する。

### Local Development

[`app/README.md`](./app/README.md) を参照。

### Infrastructure Provisioning

Terraform stateを置くS3 bucketは、最初に1回だけ作成する。

```bash
export AWS_PROFILE=portfolio-admin
cd terraform/bootstrap
terraform init
terraform apply
```

続けて、ALBとNAT Gatewayを除く環境を構築する。

```bash
cd ..
terraform init
terraform apply
```

途中でACMが証明書の検証を待つ。その間に、作成されたHosted ZoneのNSレコードを、親ドメインのDNSに登録する。

### Application Deployment

[Railsの手動deploy](./docs/deployment.md) を参照。必要な環境変数、公開、停止の手順も含む。

## Repository Structure

```text
.
├── app/                  # Rails API
├── docs/
│   ├── adr/              # Architecture Decision Records
│   ├── architecture/     # 構成図
│   ├── screenshots/      # 構築結果の画面
│   ├── deployment.md     # Railsの手動deploy手順
│   ├── rebuild.md        # 環境の全削除と再構築の手順
│   └── roadmap.md        # 構築範囲と今後の発展
├── terraform/
│   ├── bootstrap/        # Terraform stateを置くS3 bucket
│   ├── network.tf        # VPC、Subnet、Route Table
│   ├── security_groups.tf
│   ├── nat.tf            # 作業時だけ作成するNAT Gateway
│   ├── iam.tf            # EC2のIAM Role
│   ├── ec2.tf
│   ├── rds.tf
│   ├── acm.tf            # TLS証明書
│   ├── alb.tf            # 公開時だけ作成するALB
│   └── dns.tf            # Hosted ZoneとALBへのレコード
└── CLAUDE.md             # Coding agentの行動規範
```

## Development with AI

### Principles

- AIを学習・調査・レビュー・実装支援に利用する
- 学習と自身による理解を優先する
- 設計判断の主体をAIへ委譲しない
- AIが生成した内容は、採用前に自身で確認・検証する
- 状態を変更する操作や重要な実装判断は、人間による明示的な管理のもとで行う

### Responsibilities

Terraformのコードは、学習の中心となる範囲を自分で書き、それ以外はAIに任せて内容を確認した。

| 作業 | 人間 | AI |
| --- | --- | --- |
| 設計判断 | 選択肢から決定 | 選択肢とトレードオフの提示 |
| VPC、Subnet、Route Table、Security Groupのコード | 作成 | レビュー |
| それ以外のTerraformのコード | 確認 | 作成 |
| Rails API | 仕様の承認 | 作成、テスト |
| `terraform plan` | 適用前の確認 | 実行、結果の確認 |
| `terraform apply` | 実行 | 実行しない |
| EC2へのdeploy | 実行 | 手順の作成 |
| Documentation | 確認 | 下書き |
| Git | `main` へのマージ | feature branchへのcommit、Pull Requestの作成 |

### Tools

- ChatGPT: 調査、学習、設計検討、レビュー、限定的なコード生成
- Claude Code: コードベースの調査、レビュー、学習支援、実装支援

### Agent Instructions

コーディングエージェントの詳細な行動規範と権限制御については、[CLAUDE.md](./CLAUDE.md) を参照。

## Documentation

- [Roadmap](./docs/roadmap.md)
- [Architecture Decision Records](./docs/adr/)
- [Documentation Policy](./docs/documentation-policy.md)
- [Railsの手動deploy手順](./docs/deployment.md)
- [環境の全削除と再構築](./docs/rebuild.md)
- [Rails APIのローカル起動手順](./app/README.md)
- [CLAUDE.md](./CLAUDE.md)

## Future Work

本プロジェクトで構築した構成を基盤として、以下の方向へ発展させる予定である。詳細は [Roadmap](./docs/roadmap.md#future-development) を参照。

- Containerization and CI/CD: Docker、Amazon ECR、Amazon ECS、GitHub Actionsによるcontainer-based deploymentへの移行
- Operations and Observability: Metrics、Logs、Alerting、SLI / SLOなどによる観測・運用・改善

## License

All rights reserved.
