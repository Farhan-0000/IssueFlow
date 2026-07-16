require "rails_helper"

RSpec.describe "Auth Sessions", type: :request do
  let(:password) { "secret123" }
  let!(:user) { User.create!(name: "Alice", email: "alice@example.com", password: password) }

  describe "POST /api/auth/login" do
    it "authenticates with valid credentials and returns user" do
      post "/api/auth/login", params: { email: "alice@example.com", password: password }

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["user"]).to include("id", "name" => "Alice", "email" => "alice@example.com")
    end

    it "sets the session after login" do
      post "/api/auth/login", params: { email: "alice@example.com", password: password }

      get "/api/auth/me"
      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["user"]["email"]).to eq("alice@example.com")
    end

    it "returns 401 for invalid password" do
      post "/api/auth/login", params: { email: "alice@example.com", password: "wrong" }

      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body["error"]).to eq("Invalid email or password")
    end

    it "returns 401 for non-existent email" do
      post "/api/auth/login", params: { email: "nobody@example.com", password: "secret" }

      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body["error"]).to eq("Invalid email or password")
    end
  end

  describe "DELETE /api/auth/logout" do
    it "clears the session" do
      post "/api/auth/login", params: { email: "alice@example.com", password: password }

      delete "/api/auth/logout"
      expect(response).to have_http_status(:no_content)

      get "/api/auth/me"
      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "GET /api/auth/me" do
    it "returns the current user when authenticated" do
      post "/api/auth/login", params: { email: "alice@example.com", password: password }

      get "/api/auth/me"
      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["user"]["email"]).to eq("alice@example.com")
    end

    it "returns 401 when not authenticated" do
      get "/api/auth/me"
      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body["error"]).to eq("Not authenticated")
    end
  end
end
