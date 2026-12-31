# Railsの手動deploy

EC2にRubyとRailsを直接installし、systemdでPumaを起動する手順。

## 1. AWS側の準備（手元のPC）

NAT Gatewayを作成し、EC2とRDSを起動する。

```bash
cd terraform
export AWS_PROFILE=portfolio-admin
terraform apply -var enable_nat=true
aws ec2 start-instances --instance-ids "$(terraform output -raw app_instance_id)"
```

RDSを停止しているときだけ、次も実行する。

```bash
aws rds start-db-instance --db-instance-identifier aws-portfolio
aws rds wait db-instance-available --db-instance-identifier aws-portfolio
```

RDSのホスト名を控え、数分待ってからEC2に接続する。

```bash
terraform output -raw db_endpoint
aws ssm start-session --target "$(terraform output -raw app_instance_id)"
```

EC2の起動中にNAT Gatewayを作り直すと、SSM AgentがSession Manager用の接続を張り直さないことがある。その間は `TargetNotConnected` のエラーになる。数分待っても次のコマンドが `connected` を返さないときは、EC2を再起動する。

```bash
aws ssm get-connection-status --target "$(terraform output -raw app_instance_id)" --query Status --output text
aws ec2 reboot-instances --instance-ids "$(terraform output -raw app_instance_id)"
```

以降の2〜6はEC2の中で、rootになって実行する。

```bash
sudo -i
```

## 2. Rubyのinstall

```bash
apt-get -o DPkg::Lock::Timeout=300 update
apt-get -o DPkg::Lock::Timeout=300 install -y \
  build-essential autoconf pkg-config git \
  libssl-dev libyaml-dev zlib1g-dev libffi-dev libreadline-dev libgmp-dev \
  libmysqlclient-dev mysql-client
```

Ubuntu 24.04のpackageにはRuby 3.4がないため、ruby-buildでsourceからbuildする。

```bash
git clone --depth 1 https://github.com/rbenv/ruby-build.git /opt/ruby-build
MAKE_OPTS="-j2" /opt/ruby-build/bin/ruby-build --verbose 3.4.13 /usr/local
ruby -v
```

## 3. 実行ユーザーと環境変数

Pumaを動かす専用のユーザーを作る。

```bash
useradd --system --create-home --shell /usr/sbin/nologin rails
```

`DB_HOST` には、手順1で控えたRDSのホスト名を入れる。

```bash
DB_HOST=ここをRDSのホスト名に置き換える
```

パスワードと `SECRET_KEY_BASE` はEC2の中で生成し、環境変数のファイルだけに保存する。再実行すると値が変わるため、1回だけ実行する。

```bash
install -d -m 750 -o root -g rails /etc/aws-portfolio
install -m 640 -o root -g rails /dev/null /etc/aws-portfolio/app.env
cat > /etc/aws-portfolio/app.env <<EOF
RAILS_ENV=production
DB_HOST=$DB_HOST
APP_DATABASE_PASSWORD=$(openssl rand -hex 24)
SECRET_KEY_BASE=$(openssl rand -hex 64)
EOF
```

## 4. DBユーザーの作成

RDSの管理ユーザー `admin` のパスワードはSecrets Managerにある。**手元のPCの別ターミナル**で取り出し、clipboardにコピーする（WSLの場合）。

```bash
export AWS_PROFILE=portfolio-admin
SECRET_ARN=$(aws rds describe-db-instances --db-instance-identifier aws-portfolio \
  --query 'DBInstances[0].MasterUserSecret.SecretArn' --output text)
aws secretsmanager get-secret-value --secret-id "$SECRET_ARN" \
  --query SecretString --output text |
  python3 -c 'import json,sys; print(json.load(sys.stdin)["password"], end="")' | clip.exe
```

**EC2の中**で次を実行し、`Enter password:` にはコピーした値を貼り付ける。入力した文字は表示されない。

```bash
. /etc/aws-portfolio/app.env
mysql -h "$DB_HOST" -u admin -p <<EOF
CREATE USER 'app'@'%' IDENTIFIED BY '$APP_DATABASE_PASSWORD';
GRANT ALL PRIVILEGES ON app_production.* TO 'app'@'%';
SELECT user, host FROM mysql.user WHERE user = 'app';
EOF
```

Railsは `app` で接続する。`app` が操作できるのは `app_production` だけである。

## 5. コードの配置とmigration

```bash
install -d -o rails -g rails /opt/aws-portfolio
sudo -u rails -H git clone https://github.com/sky-y/aws-portfolio.git /opt/aws-portfolio
```

```bash
sudo -u rails -H bash <<'EOF'
set -euo pipefail
cd /opt/aws-portfolio/app
bundle config set --local deployment true
bundle config set --local without 'development test'
bundle install --jobs 2
set -a
. /etc/aws-portfolio/app.env
set +a
bundle exec rails db:migrate db:seed
bundle exec rails runner 'puts ActiveRecord::Base.connection.select_rows("SELECT CURRENT_USER(), DATABASE(), VERSION()").inspect'
EOF
```

最後に `app@%`、`app_production`、MySQLのversionが表示されれば、RDSに接続できている。

## 6. systemdへの登録

```bash
cat > /etc/systemd/system/aws-portfolio.service <<'EOF'
[Unit]
Description=aws-portfolio Rails API (Puma)
After=network-online.target
Wants=network-online.target

[Service]
User=rails
WorkingDirectory=/opt/aws-portfolio/app
EnvironmentFile=/etc/aws-portfolio/app.env
ExecStart=/usr/local/bin/bundle exec puma -C config/puma.rb
Restart=always

[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
systemctl enable --now aws-portfolio
```

動作を確認する。

```bash
sleep 5
systemctl status aws-portfolio --no-pager
curl -s -o /dev/null -w '%{http_code}\n' http://localhost:8080/up
```

`active (running)` と `200` が表示されれば成功。起動しないときは、logを確認する。

```bash
journalctl -u aws-portfolio -n 50 --no-pager
```

## 7. 公開（手元のPC）

ALBを作成し、NAT Gatewayを削除する。`enable_nat` を付けないので、1回のapplyで両方が済む。

```bash
terraform apply -var enable_alb=true
curl -sSI https://aws-portfolio.solarsolfa.net/up | head -1
```

`HTTP/2 200` が返れば、Internetからアクセスできる。

deploy済みの環境を再び公開するときは、手順1のうちEC2とRDSの起動だけを行い、この手順に進む。

## コードの更新

公開したまま更新するときは、`-var enable_alb=true` も付けてNAT Gatewayを作成する。付けないとALBが削除される。

```bash
terraform apply -var enable_nat=true -var enable_alb=true
```

EC2に接続し、rootになって実行する。再起動の間、数秒ほど応答が止まる。

```bash
sudo -u rails -H git -C /opt/aws-portfolio pull
sudo -u rails -H bash -c 'set -ea; . /etc/aws-portfolio/app.env; cd /opt/aws-portfolio/app; bundle install; bundle exec rails db:migrate db:seed'
systemctl restart aws-portfolio
sleep 5
curl -s -H 'X-Forwarded-Proto: https' http://localhost:8080/articles
```

記事のJSONが返れば成功。

## 作業後の停止（手元のPC）

変数を付けずにapplyし、NAT GatewayとALBを削除する。ALBは停止できないため、公開しない間は削除しておく。

```bash
terraform apply
aws ec2 stop-instances --instance-ids "$(terraform output -raw app_instance_id)"
aws rds stop-db-instance --db-instance-identifier aws-portfolio
```

RDSは、停止してから7日たつと自動で起動する。
