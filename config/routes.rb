Rails.application.routes.draw do
  mount ActionCable.server => "/cable"

  # Redirect to localhost from 127.0.0.1 to use same IP address with Vite server
  constraints(host: "127.0.0.1") do
    get "(*path)", to: redirect { |params, req| "#{req.protocol}localhost:#{req.port}/#{params[:path]}" }
  end
  get "login", to: "sessions#new", as: :login
  post "login", to: "sessions#create"
  post "login/modal", to: "sessions#modal_create", as: :modal_login
  delete "logout", to: "sessions#destroy", as: :logout
  get "session/status", to: "sessions#status", as: :session_status
  root "admin#dashboard"
  get "dashboard", to: "admin#dashboard"
  get "orders", to: "admin#orders"
  get "customers", to: "admin#customers"
  get "channels", to: "admin#channels"
  get "analysis", to: "admin#analysis"
  get "settings", to: "admin#settings"
  post "settings/notifications/:kind", to: "admin#notification_preview", as: :settings_notification_preview
  match "404", to: "errors#not_found", via: :all, as: :page_not_found
  match "500", to: "errors#internal_server_error", via: :all, as: :page_internal_error
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  match "*unmatched", to: "errors#not_found", via: :all

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
