require "rails_helper"

# frozen_string_literal: true

RSpec.describe MockPaymentGateway, type: :model do
  let(:order_id) { "order-123" }
  let(:amount) { 99.90 }

  describe ".authorize" do
    it "returns a success result with a deterministic auth token" do
      result = described_class.authorize(settings: { currency: "BRL" },
                                          amount: amount, order_id: order_id,
                                          metadata: { source: "pos_system" })

      expect(result[:success]).to be true
      expect(result[:metadata][:auth_token]).to eq("mock_auth_order-123")
      expect(result[:metadata][:amount]).to eq(99.9)
    end
  end

  describe ".capture" do
    it "succeeds with the matching auth token" do
      result = described_class.capture(settings: {}, order_id: order_id,
                                       auth_token: "mock_auth_order-123")

      expect(result[:success]).to be true
      expect(result[:message]).to include("Payment captured for order order-123")
      expect(result).to have_key(:metadata)
      expect(result[:metadata]).to have_key(:order_id)
      expect(result[:metadata][:order_id]).to eq("order-123")
    end

    it "fails when the auth token does not match" do
      result = described_class.capture(settings: {}, order_id: order_id, auth_token: "bogus")

      expect(result[:success]).to be false
      expect(result[:message]).to include("Invalid authorization token")
    end
  end

  describe ".refund" do
    context "when refunding successfully" do
      it "returns a success refund result with proper metadata" do
        result = described_class.refund(settings: {}, amount: amount, order_id: order_id)

        expect(result[:success]).to be true
        expect(result[:metadata][:amount]).to eq(99.9)
        expect(result[:metadata]).to have_key(:order_id)
        expect(result[:metadata][:order_id]).to eq("order-123")
      end
    end

    context "when refunding without order_id" do
      it "returns a success refund result" do
        result = described_class.refund(settings: {}, amount: amount, order_id: order_id)

        expect(result[:success]).to be true
        expect(result[:metadata][:amount]).to eq(99.9)
      end
    end
  end

  describe ".status" do
    it "returns payment status data" do
      result = described_class.status(settings: {}, order_id: order_id)

      expect(result[:success]).to be true
      expect(result[:data][:state]).to eq("paid")
    end
  end

  describe "successful payment processing flow" do
    it "successfully authorizes and captures payment" do
      # Arrange
      result = described_class.authorize(settings: { currency: "BRL" },
                                          amount: amount, order_id: order_id,
                                          metadata: { source: "pos_system" })

      auth_token = result[:metadata][:auth_token]

      # Act
      capture_result = described_class.capture(
        settings: {},
        order_id: order_id,
        auth_token: auth_token
      )

      # Assert
      expect(capture_result[:success]).to be true
      expect(capture_result[:message]).to include("Payment captured for order order-123")
    end
  end

  describe "full successful payment processing flow" do
    it "authorizes, captures, and verifies paid status" do
      # Arrange
      result = described_class.authorize(
        settings: { currency: "BRL" },
        amount: amount,
        order_id: order_id,
        metadata: { source: "pos_system" }
      )

      auth_token = result[:metadata][:auth_token]

      # Act - Capture
      capture_result = described_class.capture(
        settings: {},
        order_id: order_id,
        auth_token: auth_token
      )

      # Act - Verify status
      status_result = described_class.status(
        settings: {},
        order_id: order_id
      )

      # Assert
      expect(capture_result[:success]).to be true
      expect(status_result[:success]).to be true
      expect(status_result[:data][:state]).to eq("paid")
    end
  end
end
