require "rails_helper"

# Live-mode adapter specs: IntegrationsKit::Http is stubbed at the transport
# boundary, so happy and failure paths run without network. These specs also
# carry the vendored kit's line coverage in the host suite and pin the
# contracts/mocks return shapes the adapters must preserve.
RSpec.describe "IntegrationsKit real adapters" do
  def stub_http(routes)
    allow(IntegrationsKit::Http).to receive(:request) do |method, url, headers: {}, body: nil, timeout: 30|
      route = routes.find { |m, frag, _resp| m == method && url.include?(frag) }
      raise "unexpected HTTP #{method} #{url}" unless route

      resp = route[2]
      raise IntegrationsKit::AdapterError, "transport boom" if resp == :raise

      resp
    end
  end

  def stub_smtp
    session = double("smtp session")
    allow(session).to receive(:send_message)
    smtp = double("smtp")
    allow(smtp).to receive(:enable_starttls)
    allow(smtp).to receive(:start).and_yield(session)
    allow(Net::SMTP).to receive(:new).and_return(smtp)
  end

  describe IntegrationsKit::MercadoPagoGateway do
    let(:settings) { { access_token: "APP_USR_TEST" } }
    let(:search_hit) { [ :get, "payments/search", [ 200, { "results" => [ { "id" => 9 } ] } ] ] }

    it "test_connection succeeds with a valid token" do
      stub_http([ [ :get, "/users/me", [ 200, { "id" => 1 } ] ] ])
      expect(described_class.test_connection(settings:)[:success]).to be(true)
    end

    it "test_connection fails without a token" do
      expect(described_class.test_connection(settings: {})[:success]).to be(false)
    end

    it "authorize creates the payment and exposes its id" do
      stub_http([ [ :post, "/v1/payments", [ 201, { "id" => 123, "status" => "pending" } ] ] ])
      result = described_class.authorize(settings:, amount: 30.0, order_id: "ord-1")
      expect(result[:success]).to be(true)
      expect(result[:metadata][:payment_id]).to eq(123)
      expect(result[:metadata][:auth_token]).to eq("123")
    end

    it "authorize surfaces provider errors as failure hashes" do
      stub_http([ [ :post, "/v1/payments", [ 422, { "message" => "invalid amount" } ] ] ])
      result = described_class.authorize(settings:, amount: 30.0, order_id: "ord-1")
      expect(result[:success]).to be(false)
      expect(result[:message]).to include("422")
    end

    it "authorize turns transport failures into failure hashes" do
      stub_http([ [ :post, "/v1/payments", :raise ] ])
      result = described_class.authorize(settings:, amount: 30.0, order_id: "ord-1")
      expect(result[:success]).to be(false)
      expect(result[:message]).to include("transport boom")
    end

    it "status maps the provider state" do
      stub_http([ search_hit, [ :get, "/v1/payments/9", [ 200, { "status" => "approved", "transaction_amount" => 30.0 } ] ] ])
      result = described_class.status(settings:, order_id: "ord-1")
      expect(result[:success]).to be(true)
      expect(result[:data][:state]).to eq("approved")
      expect(result[:data][:captured]).to be(true)
    end

    it "status fails when no payment matches the order" do
      stub_http([ [ :get, "payments/search", [ 200, { "results" => [] } ] ] ])
      result = described_class.status(settings:, order_id: "ord-404")
      expect(result[:success]).to be(false)
      expect(result[:message]).to include("not found")
    end

    it "capture succeeds when already approved and fails while pending" do
      stub_http([ search_hit, [ :get, "/v1/payments/9", [ 200, { "status" => "approved" } ] ] ])
      expect(described_class.capture(settings:, order_id: "ord-1", auth_token: "9")[:success]).to be(true)

      stub_http([ search_hit, [ :get, "/v1/payments/9", [ 200, { "status" => "pending" } ] ] ])
      result = described_class.capture(settings:, order_id: "ord-1", auth_token: "9")
      expect(result[:success]).to be(false)
      expect(result[:message]).to include("not authorized")
    end

    it "refund posts to the located payment" do
      stub_http([ search_hit, [ :post, "/refunds", [ 201, { "id" => 77 } ] ] ])
      result = described_class.refund(settings:, amount: 10.0, order_id: "ord-1")
      expect(result[:success]).to be(true)
      expect(result[:metadata][:refund_id]).to eq(77)
    end

    it "turns provider HTTP errors and transport failures into failure hashes" do
      stub_http([ [ :get, "/users/me", [ 401, {} ] ] ])
      expect(described_class.test_connection(settings:)[:success]).to be(false)

      stub_http([ [ :get, "payments/search", :raise ] ])
      expect(described_class.status(settings:, order_id: "ord-1")[:success]).to be(false)
      expect(described_class.refund(settings:, amount: 10.0, order_id: "ord-1")[:success]).to be(false)
    end
  end

  describe IntegrationsKit::FocusNFeProvider do
    let(:settings) { { token: "tok", cnpj: "12.345.678/0001-90", environment: "homologacao" } }
    let(:args) do
      { order_id: 7, total_amount: 30.0, payment_method: "pix", customer_name: "Cli", cpf: "123",
        items: [ { number: 1, sku: "SKU1", description: "Item", quantity: 2, unit_price: 15.0 } ] }
    end

    it "test_connection succeeds with a token" do
      stub_http([ [ :get, "/v2/nfe", [ 200, {} ] ] ])
      result = described_class.test_connection(settings:)
      expect(result[:success]).to be(true)
      expect(result[:message]).to include("homologacao")
    end

    it "test_connection fails without a token" do
      expect(described_class.test_connection(settings: {})[:success]).to be(false)
    end

    it "emit_nfc_e returns the fiscal number and access key" do
      stub_http([ [ :post, "/v2/nfe", [ 201, { "numero" => 42, "chave_nfe_access_key" => "KEY1", "status" => "autorizado" } ] ] ])
      result = described_class.emit_nfc_e(settings:, args:)
      expect(result[:success]).to be(true)
      expect(result[:data][:nfc_e_number]).to eq(42)
      expect(result[:data][:access_key]).to eq("KEY1")
    end

    it "emit_nf_e surfaces provider rejection" do
      stub_http([ [ :post, "/v2/nfe", [ 422, { "mensagem" => "rejeitado" } ] ] ])
      result = described_class.emit_nf_e(settings:, args:)
      expect(result[:success]).to be(false)
      expect(result[:message]).to include("rejeitado")
    end

    it "test_connection fails on provider HTTP errors and transport failures" do
      stub_http([ [ :get, "/v2/nfe", [ 401, {} ] ] ])
      expect(described_class.test_connection(settings:)[:success]).to be(false)

      stub_http([ [ :get, "/v2/nfe", :raise ] ])
      result = described_class.test_connection(settings:)
      expect(result[:success]).to be(false)
      expect(result[:message]).to include("transport boom")
    end

    it "emit turns transport failures into failure hashes" do
      stub_http([ [ :post, "/v2/nfe", :raise ] ])
      result = described_class.emit_nfc_e(settings:, args:)
      expect(result[:success]).to be(false)
      expect(result[:message]).to include("transport boom")
    end
  end

  describe IntegrationsKit::IfoodMarketplaceProvider do
    let(:settings) { { client_id: "cid", client_secret: "sec", merchant_id: "m1" } }
    let(:token_route) { [ :post, "oauth/token", [ 200, { "accessToken" => "TOK", "expiresIn" => 300 } ] ] }

    before { described_class.instance_variable_set(:@token_cache, {}) }

    it "test_connection succeeds after the OAuth exchange" do
      stub_http([ token_route ])
      result = described_class.test_connection(settings:)
      expect(result[:success]).to be(true)
      expect(result[:message]).to include("m1")
    end

    it "test_connection fails without credentials or on refused OAuth" do
      expect(described_class.test_connection(settings: {})[:success]).to be(false)

      stub_http([ [ :post, "oauth/token", [ 401, {} ] ] ])
      expect(described_class.test_connection(settings:)[:success]).to be(false)
    end

    it "create_order posts the order and returns its number" do
      stub_http([ token_route, [ :post, "orders/v1.0/orders", [ 201, { "id" => "ord1", "status" => "pending" } ] ] ])
      result = described_class.create_order(settings:, args: { merchant_id: "m1", items: [ { "id" => "i1" } ],
                                                                total_amount: 25.0, user_id: 5 })
      expect(result[:success]).to be(true)
      expect(result[:data][:order_num]).to eq("ord1")
    end

    it "create_order surfaces provider errors" do
      stub_http([ token_route, [ :post, "orders/v1.0/orders", [ 500, { "message" => "boom" } ] ] ])
      result = described_class.create_order(settings:, args: { merchant_id: "m1", items: [], total_amount: 25.0 })
      expect(result[:success]).to be(false)
      expect(result[:message]).to include("500")
    end

    it "update_order patches the order status" do
      stub_http([ token_route, [ :patch, "/status", [ 200, { "status" => "confirmed" } ] ] ])
      result = described_class.update_order(settings:, args: { order_num: "ord1", status: "confirmed" })
      expect(result[:success]).to be(true)
      expect(result[:data][:status]).to eq("confirmed")
    end

    it "cancel_order posts the cancellation" do
      stub_http([ token_route, [ :post, "/cancel", [ 200, {} ] ] ])
      result = described_class.cancel_order(settings:, args: { order_num: "ord1", reason: "customer" })
      expect(result[:success]).to be(true)
      expect(result[:data][:status]).to eq("cancelled")
    end

    it "turns missing arguments and transport failures into failure hashes" do
      stub_http([ token_route ])
      expect(described_class.create_order(settings:, args: {})[:success]).to be(false)

      stub_http([ token_route, [ :patch, "/status", :raise ] ])
      expect(described_class.update_order(settings:, args: { order_num: "ord1" })[:success]).to be(false)

      stub_http([ token_route, [ :post, "/cancel", :raise ] ])
      expect(described_class.cancel_order(settings:, args: { order_num: "ord1" })[:success]).to be(false)
    end
  end

  describe IntegrationsKit::TwilioMessagingProvider do
    let(:settings) do
      { twilio_account_sid: "AC1", twilio_auth_token: "tok", whatsapp_from: "+5511999999999",
        sms_from: "+5511888888888" }
    end

    it "test_connection validates the account" do
      stub_http([ [ :get, "/Accounts/AC1.json", [ 200, {} ] ] ])
      expect(described_class.test_connection(settings:)[:success]).to be(true)
      expect(described_class.test_connection(settings: {})[:success]).to be(false)
    end

    it "send_whatsapp queues through the Messages API" do
      stub_http([ [ :post, "Messages.json", [ 201, { "sid" => "SM1" } ] ] ])
      result = described_class.send_whatsapp(settings:, phone: "119999", message: "oi")
      expect(result[:success]).to be(true)
      expect(result[:sid]).to eq("SM1")
    end

    it "send_whatsapp fails without a sender number" do
      result = described_class.send_whatsapp(settings: settings.except(:whatsapp_from), phone: "119999", message: "oi")
      expect(result[:success]).to be(false)
      expect(result[:message]).to include("whatsapp_from")
    end

    it "send_sms prices by 160-character segments" do
      stub_http([ [ :post, "Messages.json", [ 201, { "sid" => "SM2" } ] ] ])
      result = described_class.send_sms(settings:, phone: "119999", message: "x" * 200)
      expect(result[:success]).to be(true)
      expect(result[:cost]).to eq(0.1)
    end

    it "send_sms fails without a sender number" do
      result = described_class.send_sms(settings: settings.except(:sms_from), phone: "119999", message: "oi")
      expect(result[:success]).to be(false)
    end

    it "send_email delivers via the configured SMTP" do
      stub_smtp
      mail_settings = settings.merge(smtp_address: "smtp.example.test", smtp_user_name: "u",
                                     smtp_password: "p", smtp_from: "from@example.test")
      result = described_class.send_email(settings: mail_settings, email: "a@example.test", message: "corpo")
      expect(result[:success]).to be(true)
    end

    it "send_email fails without SMTP configuration" do
      result = described_class.send_email(settings:, email: "a@example.test", message: "corpo")
      expect(result[:success]).to be(false)
      expect(result[:message]).to include("SMTP")
    end

    it "bulk_send dispatches per type and rejects unknown types" do
      stub_http([ [ :post, "Messages.json", [ 201, { "sid" => "SMx" } ] ] ])
      stub_smtp
      mail_settings = settings.merge(smtp_address: "smtp.example.test", smtp_from: "from@example.test")
      results = described_class.bulk_send(settings: mail_settings, messages: [
        { type: "whatsapp", to: "1", body: "oi" },
        { type: "sms", to: "1", body: "oi" },
        { type: "email", to: "a@example.test", body: "oi" },
        { type: "pigeon", to: "1", body: "oi" }
      ])
      expect(results[0][:success]).to be(true)
      expect(results[1][:success]).to be(true)
      expect(results[2][:success]).to be(true)
      expect(results[3][:success]).to be(false)
      expect(results[3][:message]).to include("Unsupported")
    end
  end

  describe IntegrationsKit::Http do
    let(:transport) { double("transport") }
    let(:response) { double(code: "200", body: '{"ok":true}') }

    before do
      allow(transport).to receive(:use_ssl=)
      allow(transport).to receive(:open_timeout=)
      allow(transport).to receive(:read_timeout=)
      allow(transport).to receive(:request).and_return(response)
      allow(Net::HTTP).to receive(:new).and_return(transport)
    end

    it "parses JSON responses" do
      expect(described_class.request(:get, "https://api.example.test/x")).to eq([ 200, { "ok" => true } ])
    end

    it "builds requests for every supported verb" do
      %i[post put delete patch].each do |verb|
        code, body = described_class.request(verb, "https://api.example.test/x", body: { "a" => 1 })
        expect([ code, body ]).to eq([ 200, { "ok" => true } ])
      end
    end

    it "returns the raw body for non-JSON responses" do
      allow(transport).to receive(:request).and_return(double(code: "204", body: "plain"))
      expect(described_class.request(:get, "https://api.example.test/x")).to eq([ 204, "plain" ])
    end

    it "rejects unsupported verbs" do
      expect { described_class.request(:head, "https://api.example.test/x") }
        .to raise_error(IntegrationsKit::AdapterError, /unsupported/)
    end

    it "wraps transport failures with the host context" do
      allow(transport).to receive(:request).and_raise(IOError, "boom")
      expect { described_class.request(:get, "https://api.example.test/x") }
        .to raise_error(IntegrationsKit::AdapterError, /GET api\.example\.test failed/)
    end
  end
end
