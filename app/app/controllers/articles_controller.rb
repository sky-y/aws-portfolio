class ArticlesController < ApplicationController
  def index
    articles = Article.order(:id).limit(20)

    render json: articles.as_json(only: %i[id title body created_at])
  end
end
