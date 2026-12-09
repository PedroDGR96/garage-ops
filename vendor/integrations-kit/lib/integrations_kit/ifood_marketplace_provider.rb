# iFood marketplace (order intake/management) — implements MarketplaceProvider
# (create_order/update_order/cancel_order + test_connection).
# OAuth client-credentials flow against account.ifood.com.br; orders via
# merchant-api.ifood.com.br.
class IfoodMarketplaceProvider < (MarketplaceProvider rescue Object)
  TOKEN_URI = "https://accounts.ifood.com.br/oauth/token"
  OAUTH_GRANT = "client_credentials"

  class << self
    def create_order(settings:, args:)
      token = require_token!(settings)
      body = {
        merchantId: args.fetch(:merchant_id),
        items: Array(args[:items]),
        totalAmount: args[:total_amount].to_f,
        customer: args[:customer],
        delivery: args[:delivery]
      }.compact
      code, res = http(:post, "#{api_uri(settings)}/orders/v1.0/orders", token, body)
      return failure("iFood create_order HTTP #{code}: #{detail(res)}") unless ok?(code)

      { success: true, message: "Order created on ifood",
        data: { order_num: res["id"], merchant_id: args[:merchant_id], platform: "ifood",
                user_id: args[:user_id], items_count: (args[:items] || []).size,
                total_amount: args[:total_amount].to_f, status: res["status"] || "pending" } }
    rescue IntegrationsKit::AdapterError, KeyError => e
      failure(e.message)
    end

    def update_order(settings:, args:)
      token = require_token!(settings)
      code, res = http(:patch, "#{api_uri(settings)}/orders/v1.0/orders/#{args.fetch(:order_num)}/status",
                       token, { status: args[:status] || "pending" })
      return failure("iFood update_order HTTP #{code}: #{detail(res)}") unless ok?(code)

      { success: true, message: "Order #{args[:order_num]} updated",
        data: { order_num: args[:order_num], status: (res["status"] rescue args[:status]) || args[:status] || "pending" } }
    rescue IntegrationsKit::AdapterError, KeyError => e
      failure(e.message)
    end

    def cancel_order(settings:, args:)
      token = require_token!(settings)
      code, res = http(:post, "#{api_uri(settings)}/orders/v1.0/orders/#{args.fetch(:order_num)}/cancel", token,
                       { reason: args[:reason] })
      return failure("iFood cancel_order HTTP #{code}: #{detail(res)}") unless ok?(code)

      { success: true, message: "Order #{args[:order_num]} cancelled",
        data: { order_num: args[:order_num], status: "cancelled" } }
    rescue IntegrationsKit::AdapterError, KeyError => e
      failure(e.message)
    end

    def test_connection(settings:)
      return failure("Credenciais do iFood não configuradas") if settings[:client_id].to_s.empty? || settings[:client_secret].to_s.empty?

      token = oauth_token(settings)
      token ? { success: true, message: "iFood configurado (merchant: #{settings[:merchant_id]})" }
            : failure("iFood OAuth recusado")
    rescue IntegrationsKit::AdapterError => e
      failure(e.message)
    end

    private

    def api_uri(settings)
      (settings[:api_uri] || "https://merchant-api.ifood.com.br").to_s.sub(%r{/+\z}, "")
    end

    def require_token!(settings)
      oauth_token(settings) || raise(IntegrationsKit::AdapterError, "iFood OAuth não retornou token")
    end

    def oauth_token(settings)
      @token_cache ||= {}
      key = "#{settings[:client_id]}:#{settings[:merchant_id]}"
      cached = @token_cache[key]
      return cached[:token] if cached && cached[:expires_at] > Time.now

      code, res = IntegrationsKit::Http.request(
        :post, settings[:token_uri] || TOKEN_URI,
        headers: { "Content-Type" => "application/x-www-form-urlencoded" },
        body: URI.encode_www_form(grantType: OAUTH_GRANT, clientId: settings[:client_id].to_s,
                                  clientSecret: settings[:client_secret].to_s,
                                  authorizationCode: settings[:authorization_code] || "",
                                  authorizationCodeVerifier: settings[:code_verifier] || "",
                                  merchantId: settings[:merchant_id].to_s)
      )
      return nil unless ok?(code) && res.is_a?(Hash) && res["accessToken"]

      @token_cache[key] = { token: res["accessToken"], expires_at: Time.now + (res["expiresIn"].to_i > 0 ? res["expiresIn"].to_i : 300) }
      res["accessToken"]
    end

    def http(method, url, token, body = nil)
      IntegrationsKit::Http.request(method, url,
                                     headers: { "Authorization" => "Bearer #{token}" }, body: body)
    end

    def ok?(code) = (200..299).cover?(code)

    def detail(res)
      res.is_a?(Hash) ? (res["message"] || res["error"] || res.inspect) : res.to_s
    end

    def failure(message)
      { success: false, message: message, data: {} }
    end
  end
end
