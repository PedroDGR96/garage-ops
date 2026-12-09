# Mercado Pago Checkout Pro (payments) — implements the PaymentGateway
# contract (authorize/capture/refund/status + test_connection).
# Base URI is configurable via settings[:base_uri] (tests point it at a stub).
class MercadoPagoGateway < (PaymentGateway rescue Object)
  DEFAULT_BASE_URI = "https://api.mercadopago.com"

  class << self
    def authorize(settings:, amount:, order_id:, metadata: {})
      token = require_token!(settings)
      body = {
        transaction_amount: amount.to_f.round(2),
        description: "Order #{order_id}",
        payment_method_id: settings[:payment_method_id] || "pix",
        external_reference: order_id.to_s,
        notification_url: settings[:notification_url],
        metadata: metadata.transform_keys(&:to_s)
      }.compact
      code, res = http(:post, "#{base_uri(settings)}/v1/payments", token, body)
      return failure("Mercado Pago authorize HTTP #{code}: #{detail(res)}") unless ok?(code)

      { success: true, message: "Payment authorized for order #{order_id}",
        metadata: { auth_token: res["id"]&.to_s, order_id: order_id, amount: amount.to_f.round(2),
                    currency: settings.fetch(:currency, "BRL"), source: metadata[:source],
                    payment_id: res["id"], status: res["status"] } }
    rescue IntegrationsKit::AdapterError => e
      failure(e.message)
    end

    def capture(settings:, order_id:, auth_token:)
      # Checkout Pro payments are captured at creation; capture is a status check.
      st = status(settings: settings, order_id: order_id)
      return st unless st[:success]

      paid = %w[approved authorized].include?(st[:data][:state].to_s)
      paid ? { success: true, message: "Payment captured for order #{order_id}",
               metadata: { order_id: order_id, captured: true } }
           : failure("Mercado Pago payment not authorized (state=#{st[:data][:state]})")
    rescue IntegrationsKit::AdapterError => e
      failure(e.message)
    end

    def refund(settings:, amount:, order_id:)
      token = require_token!(settings)
      payment_id = payment_id_for(settings, token, order_id)
      return failure("Mercado Pago payment not found for order #{order_id}") unless payment_id

      code, res = http(:post, "#{base_uri(settings)}/v1/payments/#{payment_id}/refunds", token,
                       { amount: amount.to_f.round(2) })
      return failure("Mercado Pago refund HTTP #{code}: #{detail(res)}") unless ok?(code)

      { success: true, message: "Refund of #{amount} initiated for order #{order_id}",
        metadata: { order_id: order_id, amount: amount.to_f.round(2), refund_id: res["id"] } }
    rescue IntegrationsKit::AdapterError => e
      failure(e.message)
    end

    def status(settings:, order_id:)
      token = require_token!(settings)
      payment_id = payment_id_for(settings, token, order_id)
      return failure("Mercado Pago payment not found for order #{order_id}") unless payment_id

      code, res = http(:get, "#{base_uri(settings)}/v1/payments/#{payment_id}", token)
      return failure("Mercado Pago status HTTP #{code}: #{detail(res)}") unless ok?(code)

      state = res["status"].to_s
      { success: true, message: "Payment status available for order #{order_id}",
        data: { order_id: order_id, state: state, authorized: state == "authorized",
                captured: state == "approved", refunded: state == "refunded",
                amount: res["transaction_amount"].to_f } }
    rescue IntegrationsKit::AdapterError => e
      failure(e.message)
    end

    def test_connection(settings:)
      return failure("Access token do Mercado Pago não configurado") if settings[:access_token].to_s.empty?

      code, = http(:get, "#{base_uri(settings)}/users/me", settings[:access_token].to_s)
      ok?(code) ? { success: true, message: "Mercado Pago configurado", metadata: {} }
                : failure("Mercado Pago HTTP #{code} ao validar o token")
    rescue IntegrationsKit::AdapterError => e
      failure(e.message)
    end

    private

    def base_uri(settings)
      (settings[:base_uri] || DEFAULT_BASE_URI).to_s.sub(%r{/+\z}, "")
    end

    def require_token!(settings)
      token = settings[:access_token].to_s
      raise IntegrationsKit::AdapterError, "Mercado Pago access_token não configurado" if token.empty?

      token
    end

    def payment_id_for(settings, token, order_id)
      code, res = http(:get, "#{base_uri(settings)}/v1/payments/search?external_reference=#{order_id}", token)
      return nil unless ok?(code) && res.is_a?(Hash)

      first = (res["results"] || []).first
      first && first["id"]
    end

    def http(method, url, token, body = nil)
      IntegrationsKit::Http.request(method, url,
                                     headers: { "Authorization" => "Bearer #{token}" }, body: body)
    end

    def ok?(code) = (200..299).cover?(code)

    def detail(res)
      res.is_a?(Hash) ? (res["message"] || res["cause"] || res.inspect) : res.to_s
    end

    def failure(message)
      { success: false, message: message, metadata: {} }
    end
  end
end
