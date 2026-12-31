# ADR-0003: AWSの操作にはIAM Identity Centerを使う

- Status: Accepted
- Date: 2026-12-21（記録: 2026-12-31）

## Context

Management ConsoleとTerraformからAWSを操作するために、rootユーザー以外の認証方法を決める必要があった。

Terraformは、EC2やRDSに加えてIAM Roleも作成する。そのため、この認証で得る権限は強いものになる。認証情報が漏れたときの影響を小さくすることを重視した。

## Decision

- AWSの操作にはIAM Identity Centerを使い、一時的な認証情報でアクセスする
- 既存のIAMユーザーは削除し、アクセスキーは作らない
- 権限はGroupに割り当てる
- 構築中は `AdministratorAccess` を使い、必要な権限への絞り込みは構築後に検討する

IAM Identity Centerを選んだ理由は、認証情報の有効期間が短いためである。アクセスキーは無効にするまで使えるが、IAM Identity Centerの認証情報は一定時間で失効する。企業で一般的な形に合わせることも考慮した。

## Alternatives

### IAMユーザーとアクセスキー

設定が最も少なく、Terraformからもそのまま使える。

採用しなかった理由は、アクセスキーの有効期間が長く、漏れた場合は無効にするまで使われ続けるためである。

### IAMユーザーからMFAを使ってRoleに切り替える

アクセスキーだけでは操作できず、MFAを使ってRoleに切り替えたときだけ一時的な権限を得る。

採用しなかった理由は、長期間有効なアクセスキーが残るためである。

## Consequences

- 認証が失効するたびに、`aws sso login` でサインインし直す必要がある
- セッションの長さは8時間とした。その間は、`AdministratorAccess` の権限を持つ認証情報が有効になる
- IAM Identity Centerを使うためにAWS Organizationsを有効にした。このアカウントは管理アカウントになるが、1アカウントの構成であるため許容する

## Revisit Conditions

- 権限を絞り込む場合。あわせてセッションの長さも見直す
- AWSアカウントを複数に分ける場合
