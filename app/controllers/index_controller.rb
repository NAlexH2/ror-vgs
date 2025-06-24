class IndexController < ApplicationController
  require "apicalypse"
  require "date"
  def index
    @games = session[:games] || []
  end

  def produce
    @games = []
    game_name = params[:game_name]
    params_max_result = params[:limit].to_i
    params_max_result = 10 if params_max_result > 10 || params_max_result <= 0
    @games = get_igdb_search(game_name, params_max_result)
    session[:games] = @games
    redirect_to root_path
  end

  private
    def rating_img_producer(x)
      case x
      when 6
        ActionController::Base.helpers.image_path("RP.svg")
      when 7, 8
        ActionController::Base.helpers.image_path("E.svg")
      when 9
        ActionController::Base.helpers.image_path("E10plus.svg")
      when 10
        ActionController::Base.helpers.image_path("T.svg")
      when 11
        ActionController::Base.helpers.image_path("M.svg")
      when 12
        ActionController::Base.helpers.image_path("AO.svg")
      else
        ActionController::Base.helpers.image_path("RP.svg")
      end
    end
  def get_igdb_auth_token
    uri = URI("https://id.twitch.tv/oauth2/token?client_id=#{ENV["IGDB_CLIENT_KEY"]}" \
                "&client_secret=#{ENV["IGDB_SECRET_KEY"]}" \
                "&grant_type=client_credentials")
    https = Net::HTTP.new(uri.host, uri.port)
    https.use_ssl = true
    request = Net::HTTP::Post.new(uri)
    response = https.request(request)
    JSON.parse(response.body)["access_token"]
  end


  # Tackle another time... Sad.
  # def analyze_box_art(image_url)
  #   unless image_url.include?("nocover.png")
  #     client = Google::Cloud::Vision.image_annotator
  #     response = client.label_detection(image: image_url)
  #     labels = response.response[0].label_annotations
  #     label_arr = []
  #
  #     labels.each do |label|
  #       label_arr << label.description
  #     end
  #
  #     label_arr = label_arr.join(", ")
  #     return label_arr
  #   end
  #   "No alt text available"
  # end

  def get_igdb_search(game_name, limit)
    @games = []
    auth_token = get_igdb_auth_token
    uri = URI("https://api.igdb.com/v4/games/")
    api_query = "?where=first_release_date!=null&fields=id,name,first_release_date,aggregated_rating,platforms.name,age_ratings.category,age_ratings.rating,cover.url&limit=#{limit}&search=#{game_name}"
    https = Net::HTTP.new(uri.host, uri.port)
    https.use_ssl = true
    request = Net::HTTP::Post.new(uri+api_query)
    request["Client-ID"]      = ENV["IGDB_CLIENT_KEY"]
    request["Authorization"]  = "Bearer #{auth_token}"
    request["X-User-Agent"]   = "ruby-apicalypse"

    response = https.request(request)
    json_response = JSON[response.body].sort_by { |g| g["first_release_date"] }

    for g in json_response do
      g["first_release_date"] = Time.at(g["first_release_date"]).strftime("%Y-%m-%d")
      if g["age_ratings"].present?
        g["age_ratings"] = g["age_ratings"].select { |rating| rating["category"] == 1 }
        if g["age_ratings"].length > 0
          g["age_ratings"][0]["rating"] = rating_img_producer(g["age_ratings"][0]["rating"])
        end
      end
      if g["aggregated_rating"].present?
        g["aggregated_rating"] = g["aggregated_rating"].to_i
      end
      if g["cover"].present? and g["cover"].length > 0
        g["cover"]["url"] = g["cover"]["url"].sub!("t_thumb", "t_cover_big_2x")
        g["cover"]["url"] = "https:#{g["cover"]["url"]}"
        # g["cover"]["alt_text"] = JSON.parse(analyze_box_art(g["cover"]["url"]))
      end
    end
    json_response
  end
end
