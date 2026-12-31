require "test_helper"

class ArticlesTest < ActionDispatch::IntegrationTest
  test "保存されている記事をid順にJSONで返す" do
    get "/articles"

    assert_response :success
    assert_equal %w[1件目 2件目], response.parsed_body.map { |article| article["title"] }
    assert_equal %w[id title body created_at], response.parsed_body.first.keys
  end
end
