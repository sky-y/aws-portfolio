# ADR-0004: RDSの管理パスワードはSecrets Managerで管理し、Railsは専用ユーザーで接続する

- Status: Accepted
- Date: 2026-12-31（記録: 2026-12-31）

## Context

RDS for MySQLを作成するには、管理ユーザーのパスワードが必要になる。Terraformでパスワードを指定する方法によっては、その値がstateに平文で残る。

また、RailsがRDSに接続するときのユーザーも決める必要があった。

## Decision

- 管理ユーザー（`admin`）のパスワードはRDSに生成させ、Secrets Managerで管理する（`manage_master_user_password`）
- Railsは管理ユーザーを使わず、`app_production` だけを操作できる専用ユーザー（`app`）で接続する
- 専用ユーザーのパスワードはEC2の中で生成し、EC2上の環境変数のファイルに保存する

ユーザーを分ける理由は以下のとおり。

- Railsに脆弱性があった場合でも、管理ユーザーの権限は渡らず、影響を `app_production` の範囲に抑えられる
- 管理ユーザーのパスワードは自動でrotationされる。Railsが管理ユーザーを使うと、rotationの後に接続できなくなる

## Alternatives

### Terraformの`random_password`で生成する

Secrets Managerの料金がかからない。

採用しなかった理由は、パスワードがTerraform stateに平文で残るためである。

### Railsも管理ユーザーで接続する

専用ユーザーを作る手順が不要になる。

採用しなかった理由は、上記の権限とrotationの問題があるためである。

## Consequences

- 管理ユーザーのパスワードは、リポジトリとTerraform stateに残らない
- Secrets Managerの料金が月0.40ドルほどかかる
- 専用ユーザーはTerraformの管理対象ではない。RDSを作り直した場合は、[deploy手順](../deployment.md) に従って手動で作成する
- 専用ユーザーのパスワードは自動でrotationされない。変更する場合は、RDSとEC2の両方を更新する

## Revisit Conditions

- EC2を複数にする場合や、ECSへ移行する場合。パスワードをEC2上のファイルに置く方法を見直す
