# app

Phase 0で使用するRails API（API mode）。

## Versions

- Ruby: `.ruby-version` を参照
- Rails: `Gemfile.lock` を参照
- Local MySQL: `compose.yaml` を参照

## Local Development

ローカルではDatabaseのみDockerで起動し、Rails自体はホスト上で実行する。

```bash
cd app
docker compose up -d
bin/rails db:prepare
bundle exec puma -C config/puma.rb
```

Health check:

```bash
curl -i http://localhost:8080/up
```

## Notes

- Pumaのdefault portは `config/puma.rb` で `8080` に設定している。
- `bin/rails server` はRails側のdefault port（3000）を使い、`config/puma.rb` の `port` 設定を上書きする。8080で起動する場合は `bundle exec puma -C config/puma.rb` を使うか、`bin/rails server -p 8080` を指定する。
