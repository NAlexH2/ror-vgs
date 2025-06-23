class IndexController < ApplicationController
  def index
    @games = params[:games].presence || []
  end

  def produce
    @games = []
    test_list = (1..15).to_a
    game_name = params[:game_name]
    params_max_result = params[:limit].to_i
    params_max_result = 10 if params_max_result > 10 || params_max_result <= 0
    @games = test_list.first(params_max_result)

    redirect_to root_path(games: @games)
  end
end
