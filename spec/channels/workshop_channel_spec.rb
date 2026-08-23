require "rails_helper"

RSpec.describe WorkshopChannel, type: :channel do
  it "streams from the business workshop stream" do
    business = create(:business)
    stub_connection(business: business)

    subscribe

    expect(subscription).to be_confirmed
    expect(subscription).to have_stream_from(WorkshopChannel.stream_name(business.id))
  end

  it "builds a namespaced stream name per business" do
    expect(WorkshopChannel.stream_name(42)).to eq("workshop_42")
  end
end
