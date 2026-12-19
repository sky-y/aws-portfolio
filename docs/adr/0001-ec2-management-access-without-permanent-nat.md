# ADR-0001: EC2管理はSession Managerのみとし、NAT Gatewayは作業時のみ作成する

- Status: Accepted
- Date: 2026-12-19
- Phase: Phase 0

## Context

Phase 0では、Application用EC2をPrivate Subnet（App Private A）に配置する。EC2管理にはSystems Manager Session Managerを使用する（`docs/roadmap.md`のCurrent Design Decisions）。

また、NAT Gatewayは必要なときに作成し、不要時には削除できる運用とすることも決定済みである。

Session Managerを使用するには、EC2上のSSM AgentがSSM関連のAWS endpointへHTTPSで接続できる必要がある。Private SubnetのEC2がその経路を得るには、NAT GatewayまたはVPC Interface Endpointが必要になる。

そのため、NAT Gatewayを削除している間はSession ManagerでEC2へ接続できない。この状態をどう扱うかを決める必要があった。

NAT GatewayとVPC Interface Endpointは、いずれも作成している間は時間単位の課金が発生する。

## Decision

- EC2管理はSession Managerのみで行う
- NAT GatewayはEC2で作業するとき（Application deployment、package installなど）にのみ作成し、作業後に削除する
- NAT Gatewayが存在しない間は、Session ManagerでEC2へ接続できないことを許容する
- 使用しない間、EC2を停止する

## Alternatives

### VPC Interface Endpoint（ssm / ssmmessages / ec2messages）

NAT Gatewayなしで、Session ManagerによるEC2管理ができる。

採用しなかった理由は以下のとおり。

- Interface Endpointは作成している間ずっと時間単位の課金が発生する
- Interface EndpointではInternetへ出られない。Phase 0ではRailsをEC2へ手動でdeployするため、`apt`や`bundle install`の作業中はNAT Gatewayも必要になる。この場合、作業中はNAT GatewayとInterface Endpointの両方に課金される

### EC2 Instance Connect Endpoint

時間単位の課金がなく、NAT GatewayなしでPrivate SubnetのEC2へ接続できる。

採用しなかった理由は以下のとおり。

- 接続方式がSSHであり、App Security GroupにTCP 22のinboundを追加する必要がある
- 「EC2への直接SSH accessは原則として使用しない」「EC2管理にはSession Managerを使用する」という既存の決定を変更することになる
- Session ManagerはS3やCloudWatch Logsへsession内の操作内容を記録できるが、EC2 Instance Connect Endpointではsession内の操作内容は記録されない

### Session ManagerとEC2 Instance Connect Endpointの併用

NAT Gatewayがある間はSession Manager、ない間はEC2 Instance Connect Endpointを使う案。

採用しなかった理由は以下のとおり。

- 接続経路が2つになり、Security GroupとIAMの設定、および説明すべき内容が増える

## Consequences

- App Security Groupのinboundは、ALBからのHTTP :8080のみのままとなる
- NAT Gatewayを削除している間は、EC2内部の調査（logの確認、processの確認など）ができない。調査が必要な場合はNAT Gatewayを作成してから接続する
- NAT Gatewayを作成・削除するたびに、App Private Route Tableの`0.0.0.0/0`のrouteを追加・削除する必要がある
- 費用は、主に作業している時間のNAT Gateway料金と、EC2停止中のEBS料金になる

## Revisit Conditions

- NAT Gatewayが存在しない間にEC2内部の調査が必要になる場面が多くなった場合
- Application deploymentの方式が変わり、作業中のInternet accessが不要になった場合（Phase 1以降のContainerizationなど）
