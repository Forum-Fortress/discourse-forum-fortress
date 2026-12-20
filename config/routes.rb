# frozen_string_literal: true

ForumFortress::Engine.routes.draw do
  get "/status" => "admin#status"
  get "/portal" => "admin#portal"
  post "/test" => "admin#test"
  post "/refresh" => "admin#refresh"
  post "/register" => "admin#register"
  post "/portal" => "admin#portal"
end

Discourse::Application.routes.draw do
  mount ::ForumFortress::Engine, at: "forum-fortress"

  get "/admin/plugins/discourse-forum-fortress/dashboard" => "admin/plugins#show",
      defaults: { plugin_id: "discourse-forum-fortress" },
      constraints: AdminConstraint.new
end
