Rails.application.routes.draw do
  namespace :api do
    get "health", to: "health#show"

    namespace :auth do
      post "register", to: "registrations#create"
      post "login", to: "sessions#create"
      delete "logout", to: "sessions#destroy"
      get "me", to: "sessions#show"
    end

    resources :workspaces, only: [ :index, :show, :create, :update, :destroy ] do
      resources :members, only: [ :index, :create, :update, :destroy ],
        controller: "workspaces/members"
      resources :labels, only: [ :index, :create, :update, :destroy ],
        controller: "workspaces/labels"
      resources :projects, only: [ :index, :show, :create, :update, :destroy ],
        controller: "workspaces/projects" do
        resources :issues, only: [ :index, :show, :create, :update, :destroy ],
          controller: "workspaces/issues" do
          resources :comments, only: [ :index, :create, :update, :destroy ],
            controller: "workspaces/comments"
          resources :activities, only: [ :index ],
            controller: "workspaces/activities"
        end
      end
    end
  end
end
