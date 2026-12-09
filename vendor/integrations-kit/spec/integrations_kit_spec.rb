require "spec_helper"

# Redone kit contract: every adapter fails loud (success:false Hash) without
# credentials, never raises raw, never silently falls back to a mock.
RSpec.describe "IntegrationsKit redone kit" do
  it "exposes the four live adapters" do
    expect(IntegrationsKit::VERSION).to eq("0.1.0")
    expect(defined?(IntegrationsKit::MercadoPagoGateway)).to be_truthy
    expect(defined?(IntegrationsKit::FocusNFeProvider)).to be_truthy
    expect(defined?(IntegrationsKit::IfoodMarketplaceProvider)).to be_truthy
    expect(defined?(IntegrationsKit::TwilioMessagingProvider)).to be_truthy
  end

  it "MercadoPago test_connection fails without token" do
    expect(IntegrationsKit::MercadoPagoGateway.test_connection(settings: {})[:success]).to be(false)
  end

  it "FocusNFe test_connection fails without token" do
    expect(IntegrationsKit::FocusNFeProvider.test_connection(settings: {})[:success]).to be(false)
  end

  it "iFood test_connection fails without credentials" do
    expect(IntegrationsKit::IfoodMarketplaceProvider.test_connection(settings: {})[:success]).to be(false)
  end

  it "Twilio test_connection fails without credentials" do
    expect(IntegrationsKit::TwilioMessagingProvider.test_connection(settings: {})[:success]).to be(false)
  end

  it "Result builders produce Hash-accessible success/failure shapes" do
    ok = IntegrationsKit::Result.success(message: "Status approved", data: { state: "approved" })
    expect(ok[:success]).to be(true)
    expect(ok[:message]).to eq("Status approved")
    expect(ok.dig(:data, :state)).to eq("approved")
    expect(ok.success?).to be(true)

    err = IntegrationsKit::Result.failure(message: "Mercado Pago: HTTP 500")
    expect(err[:success]).to be(false)
    expect(err[:message]).to eq("Mercado Pago: HTTP 500")
    expect(err.failure?).to be(true)
  end

  it "adapters subclass the app contracts when loaded in-app" do
    skip "needs the host app contracts (PaymentGateway etc.) — covered by the vertical's own suite" unless defined?(::PaymentGateway)
    expect(IntegrationsKit::MercadoPagoGateway.ancestors).to include(::PaymentGateway)
  end
end
