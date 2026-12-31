require "test_helper"

class ArticleTest < ActiveSupport::TestCase
  test "titleとbodyがないと保存できない" do
    article = Article.new

    assert_not article.valid?
    assert_equal %i[body title], article.errors.attribute_names.sort
  end
end
