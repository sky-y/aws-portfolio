# AWS Portfolio

## Overview

このプロジェクトは、AWS上にWebアプリケーション用インフラを構築することを題材としたポートフォリオである。

主な目的は、インフラ・クラウド技術の学習と実践であり、アプリケーション開発自体は主目的ではない。

ALB、EC2、RDS for MySQLを用いたWebアプリケーション構成を、Terraformで構築する。

現在構築中である。未記載の内容は [Issues](https://github.com/sky-y/aws-portfolio/issues) で管理している。

## Architecture

![Architecture](./docs/architecture/phase-0.png)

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

構成図の編集用ファイルは [`docs/architecture/phase-0.drawio`](./docs/architecture/phase-0.drawio) に配置している。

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

詳細な判断過程はADRを参照。

- [ADR-0001: EC2管理はSession Managerのみとし、NAT Gatewayは作業時のみ作成する](./docs/adr/0001-ec2-management-access-without-permanent-nat.md)

## Development with AI

### Principles

- AIを学習・調査・レビュー・実装支援に利用する
- 学習と自身による理解を優先する
- 設計判断の主体をAIへ委譲しない
- AIが生成した内容は、採用前に自身で確認・検証する
- 状態を変更する操作や重要な実装判断は、人間による明示的な管理のもとで行う

### Tools

- ChatGPT: 調査、学習、設計検討、レビュー、限定的なコード生成
- Claude Code: コードベースの調査、レビュー、学習支援、実装支援

### Agent Instructions

コーディングエージェントの詳細な行動規範と権限制御については、[CLAUDE.md](./CLAUDE.md) を参照。

## Documentation

- [Roadmap](./docs/roadmap.md)
- [Architecture Decision Records](./docs/adr/)
- [Documentation Policy](./docs/documentation-policy.md)
- [Rails APIのローカル起動手順](./app/README.md)
- [CLAUDE.md](./CLAUDE.md)

## Future Work

本プロジェクトで構築した構成を基盤として、以下の方向へ発展させる予定である。詳細は [Roadmap](./docs/roadmap.md#future-development) を参照。

- Containerization and CI/CD: Docker、Amazon ECR、Amazon ECS、GitHub Actionsによるcontainer-based deploymentへの移行
- Operations and Observability: Metrics、Logs、Alerting、SLI / SLOなどによる観測・運用・改善

## License

All rights reserved.
