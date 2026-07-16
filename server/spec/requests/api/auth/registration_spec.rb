require "rails_helper"

RSpec.describe "POST /api/auth/register", type: :request do
  let(:valid_params) do
    { name: "Alice", email: "alice@example.com", password: "secret123", password_confirmation: "secret123" }
  end

  it "creates a new user and returns user JSON" do
    expect {
      post "/api/auth/register", params: valid_params
    }.to change(User, :count).by(1)

    expect(response).to have_http_status(:created)
    json = response.parsed_body
    expect(json["user"]).to include("id", "name" => "Alice", "email" => "alice@example.com")
  end

  it "sets the session after registration" do
    post "/api/auth/register", params: valid_params

    get "/api/auth/me"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["user"]["email"]).to eq("alice@example.com")
  end

  it "returns errors for invalid data" do
    post "/api/auth/register", params: { name: "", email: "", password: "" }

    expect(response).to have_http_status(:unprocessable_entity)
    expect(response.parsed_body["errors"]).to be_present
  end

  it "returns errors for duplicate email" do
    User.create!(name: "Bob", email: "alice@example.com", password: "secret")

    post "/api/auth/register", params: valid_params

    expect(response).to have_http_status(:unprocessable_entity)
    expect(response.parsed_body["errors"]).to include(/already been taken/i)
  end
end
