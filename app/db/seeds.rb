# 何度実行しても、同じ記事が重複して作られることはない
[
  { title: "Railsからの応答", body: "この記事は、EC2で動くRailsがRDS for MySQLから読み出しています。" },
  { title: "通信経路", body: "ALBがHTTPSで受けたリクエストを、Private SubnetのEC2へHTTPで転送しています。" }
].each do |attributes|
  Article.find_or_create_by!(title: attributes[:title]) { |article| article.body = attributes[:body] }
end
