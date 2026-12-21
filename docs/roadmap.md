# Project Roadmap

## Overview

このRoadmapは、本Projectで構築するAWS構成の範囲と、今後の発展の方向性を示す。

本Projectの主目的は、AWS、Terraform、Docker、CI/CD、ObservabilityなどのInfrastructure / Cloud技術を、設計・構築・運用を通して理解することである。

本Projectでは、まずALB、EC2、RDSを用いた基本的なWeb Application構成をTerraformで構築する。その後、ContainerizationとCI/CD、運用とObservabilityへと構成を発展させる。

重要なArchitecture Decisionとその理由は、必要に応じてADRへ記録する。

---

## Current Scope — AWS Fundamentals + IaC Fundamentals

### Goal

典型的なWeb ApplicationをAWS上にTerraformで構築し、主要なAWS resourceの役割と通信経路を理解する。

Management Consoleによる手動構築は行わず、最初からTerraformで構築する。

### Learning Objectives

- VPCの基本構造を理解する
- Public Subnet / Private Subnetの役割を理解する
- Route Tableによるroutingを理解する
- Internet GatewayとNAT Gatewayの役割を理解する
- Security Groupによる通信制御を理解する
- Application Load BalancerからEC2への通信を理解する
- EC2からRDSへの通信を理解する
- ACMを利用したHTTPS terminationを理解する
- Systems Manager Session ManagerによるEC2管理を理解する
- AWS resourceとTerraform resourceの対応を理解する
- Terraformの基本的なstate管理を理解する

特に、InternetからApplicationまでのrequestとresponseが、どのresourceを経由するか説明できることを重視する。

### Architecture

Rails APIをAWS上で動作させる。

主要な構成要素は以下とする。

- VPC
- Public Subnet
- Private Subnet
- Route Table
- Internet Gateway
- NAT Gateway
- Security Group
- Application Load Balancer
- EC2
- RDS for MySQL
- ACM
- Route 53
- Systems Manager Session Manager
- Terraform
- S3 backend for Terraform state

ApplicationはRuby on RailsをAPI modeで使用する。

EC2のOSにはUbuntu LTSを使用する。

基本的なrequest pathは以下とする。

```text
Internet
   |
 HTTPS
   |
   v
  ALB
   |
 HTTP :8080
   |
   v
EC2 / Puma
   |
   v
RDS for MySQL
```

### Current Design Decisions

現時点で以下を採用する。

- ALB用Subnetのみ2 Availability Zonesに配置する
- Application用EC2は単一instanceとする
- EC2はPrivate Subnetへ配置する
- DatabaseにはRDS for MySQLを使用する
- InternetからALBまではHTTPSを使用する
- TLS certificateはACMで管理する
- ALBからEC2 / PumaまではHTTPを使用する
- Pumaはport `8080`でlistenする
- EC2への直接SSH accessは原則として使用しない
- EC2管理にはSystems Manager Session Managerを使用する
- NAT Gatewayは必要なときに作成し、不要時には削除できる運用とする
- 使用しない間、EC2を停止する。NAT Gatewayがない間のEC2管理の扱いは [ADR-0001](adr/0001-ec2-management-access-without-permanent-nat.md) を参照
- EC2 Security GroupのoutboundはAll trafficを許可する
- Network ACLはAWS defaultのAllow Allを維持する
- RailsはEC2へ直接installする
- Application deploymentは手動で行う
- Containerizationは行わない

### Infrastructure as Code

AWS構成はTerraformで構築する。

ここでのTerraformの主目的は、高度なTerraform architectureを作ることではない。

AWS resourceと、Terraform上のresource definitionを対応付けて理解することを目的とする。

Terraform stateはS3で管理する。

### Deliverables

- AWS Architecture Diagram
- Terraformで構築したAWS environment
- AWS上で動作するRails API
- HTTPS endpoint
- Terraform source code
- 必要なArchitecture Decision Record
- 構築・検証に関するDocumentation

### Out of Scope

以下は対象外とし、今後の発展で扱う。

- DockerによるApplication deployment
- Amazon ECR
- Amazon ECS
- Automated CI/CD
- Automated deployment
- Application instanceのhigh availability
- Kubernetes
- 高度なObservability
- SLI / SLO
- Formal Incident Management

### Completion Criteria

少なくとも以下を説明・実行できる状態になった時点で完了とする。

- 主要なAWS resourceの役割を説明できる
- InternetからApplicationまでの通信経路を説明できる
- ALBからEC2までの通信経路を説明できる
- EC2からRDSまでの通信経路を説明できる
- Public / Private Subnetの配置理由を説明できる
- Route TableとSecurity Groupが通信に与える影響を説明できる
- Terraformで構成を構築・再現できる
- Rails APIをAWS上で公開できる

---

## Future Development

上記の構成を基盤として、以下の方向へ発展させる。

具体的な構成は、学習結果や設計判断によって変更する可能性がある。

### Containerization and CI/CD

EC2への直接deploymentから、ContainerizationとCI/CDを利用するArchitectureへ移行する。

大きなArchitecture変更であるため、実装の前に設計と意思決定を行い、ADRとして記録する。

現在のdeployment modelは以下である。

```text
GitHub
   |
manual deployment
   |
   v
 EC2
   |
Rails / Puma
```

想定する方向性は以下である。

```text
GitHub
   |
 CI/CD
   |
   v
Container Image
   |
   v
  ECR
   |
   v
  ECS
```

主要候補とするtechnologyは以下である。

- Docker
- Amazon ECR
- Amazon ECS
- Terraform
- GitHub Actions

設計時に、少なくとも以下を検討・決定する。

- ECSの実行方式
- Terraform module structure
- Environment separation
- Secrets management
- Database migration strategy
- Container image tagging
- Deployment strategy
- Rollback strategy
- CI/CDとTerraformの責務境界

### Operations and Observability

構築したSystemを、deploy可能な状態から、観測・診断・復旧・改善できる状態へ発展させる。

以下のcycleを経験することを目標とする。

```text
Define expected behavior
        |
        v
Observe
        |
        v
Detect
        |
        v
Investigate
        |
        v
Recover
        |
        v
Improve
```

現時点では以下を候補とする。すべてを採用することを前提とはしない。

- CloudWatch Metrics
- CloudWatch Logs
- CloudWatch Alarms
- Application metrics
- Structured logging
- OpenTelemetry
- Prometheus
- Grafana
- SLI / SLO
- Incident response
- Runbook
- Failure simulation
- Rollback

学習目的を満たす最小限のObservability stackは、設計時に決定する。

### Possible Extensions

上記の発展を終えた後、必要に応じてApplication / AI領域への拡張を検討する。

現時点の候補には以下がある。

- Python
- FastAPI
- LLM API
- RAG
- AI Agent
- AI Application
- AI Platform / LLMOps concepts

Operations and ObservabilityまではRailsをApplication frameworkとして使用し、Infrastructure / Cloud / Operationsの学習に集中する。

---

## Documentation

各Documentの責務は以下とする。

### `README.md`

Projectの入口として、以下を扱う。

- Project overview
- Purpose
- Current status
- Major technologies
- Repository navigation

### `docs/roadmap.md`

Projectの構築範囲と発展計画として、以下を扱う。

- Scope
- Learning objectives
- Planned progression
- Deliverables
- Completion criteria

### `docs/adr/`

重要なArchitecture Decisionについて、以下を扱う。

- Context
- Decision
- Alternatives
- Consequences
- Revisit conditions

詳細な意思決定理由を複数Documentへ重複して記録せず、必要に応じてADRを参照する。

---

## Roadmap Principles

### Design Before Implementation

大きなArchitecture変更は、実装する前に設計する。

### Keep the Scope Explicit

学習目的に直接関係しないtechnologyは、意図的に後回しにする。

### Prefer Explainability Over Feature Count

使用しているAWS serviceやtoolの数ではなく、Architectureとその判断を説明できることを重視する。

### Treat Operations as Part of the System

Deploymentを完成地点とは考えない。

最終的にSystemを観測・診断・復旧・改善できる状態を目指す。

### Allow the Roadmap to Evolve

Roadmapは学習結果や設計判断によって変更できる。

ただし、重要なArchitecture Decisionの変更は暗黙に上書きせず、必要に応じてADRへ記録する。
