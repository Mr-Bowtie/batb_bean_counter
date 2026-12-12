Rails.application.routes.draw do
  devise_for :users, skip: [:registrations]
  resources :pay_period_breakdowns do
    resources :bill_records, only: :create do
      patch :paid_status, on: :member
    end
  end
  resources :bill_records, only: %i[ edit update ]
  resources :payment_sources
  resources :bills
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  get "show_bills_in_period" => "bills#show_bills_in_period"

  # Render dynamic PWA files from app/views/pwa/*
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest

  # Defines the root path route ("/")
  root "bills#index"
end
