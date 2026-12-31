# ADR-0002: Terraform stateはS3に置き、S3 native lockingで排他制御する

- Status: Accepted
- Date: 2026-12-25（記録: 2026-12-31）

## Context

Terraformは、管理しているresourceの情報をstateに記録する。AWS環境の構築を始める前に、stateの置き場所と、同時実行を防ぐ方法を決める必要があった。

stateをS3に置く場合は、そのbucketを何で作るかも問題になる。bucketを作る前には、S3 backendを使えないためである。

## Decision

- Terraform stateはS3に置く
- 排他制御にはS3 native locking（`use_lockfile`）を使う
- state用のbucketは、別のTerraform構成（`terraform/bootstrap/`）で作成する。この構成自身のstateは手元に置く
- bucketではVersioningを有効にし、Public accessをすべてブロックする

S3に置く理由は以下のとおり。

- 複数人で作業する場合に、stateの共有と排他制御ができる
- 手元のPCのストレージが壊れても、stateを失わない

本プロジェクトの作業者は1人だが、複数人で作業する場合にも使える方式を選んだ。

## Alternatives

### stateを手元のPCに置く

追加のresourceが不要で、すぐに始められる。

採用しなかった理由は、上記の共有と保全ができないためである。

### DynamoDBで排他制御する

S3 backendで以前から使われてきた方式である。

採用しなかった理由は、Terraformで非推奨になっており、DynamoDBのtableも別に必要になるためである。

### state用のbucketをAWS CLIまたはManagement Consoleで作る

Terraformの構成を分けずに済む。

採用しなかった理由は、bucketの設定がTerraformのコードに残らず、設定のずれも検出できないためである。

## Consequences

- S3 native lockingを使うため、Terraform 1.11以上が必要になる
- `terraform/bootstrap/` のstateは手元にしかない。失った場合は、`terraform import` でbucketとその設定を取り込み直す
- stateは機密情報を含む場合があるため、bucketへのアクセス権限を管理する必要がある

## Revisit Conditions

- 環境を複数に分け、stateも分割する場合
