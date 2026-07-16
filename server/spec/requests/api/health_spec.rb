require "rails_helper"

RSpec.describe "GET /api/health", type: :request do
  it "returns a successful health status" do
    get "/api/health"

    expect(response).to have_http_status(:ok)
    expect(response.content_type).to include("application/json")

    body = response.parsed_body
    expect(body["status"]).to eq("ok")
    expect(body).to have_key("timestamp")
    expect(body["database"]).to be_in([ true, false ])
  end
end
