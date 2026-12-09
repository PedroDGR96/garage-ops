# Focus NFe (fiscal documents) — implements FiscalProvider
# (emit_nfc_e/emit_nf_e + test_connection).
class FocusNFeProvider < (FiscalProvider rescue Object)
  DEFAULT_BASE_URI = "https://homologacao.focusnfe.com.br"

  class << self
    def emit_nfc_e(settings:, args:)
      emit(settings, args, "nfe")
    end

    def emit_nf_e(settings:, args:)
      emit(settings, args, "nfe")
    end

    def test_connection(settings:)
      return failure("Token da Focus NFe não configurado") if settings[:token].to_s.empty?

      code, = http(:get, "#{base_uri(settings)}/v2/nfe?per_page=1", auth(settings))
      ok?(code) ? { success: true, message: "Focus NFe configurado — ambiente #{environment(settings)}" }
                : failure("Focus NFe HTTP #{code} ao validar o token")
    rescue IntegrationsKit::AdapterError => e
      failure(e.message)
    end

    private

    def emit(settings, args, kind)
      token = require_token!(settings)
      body = {
        nature_of_operation: args[:nature_of_operation] || "VENDA",
        cnpj_emitente: settings[:cnpj].to_s,
        cpf_destinatario: args[:cpf],
        nome_destinatario: args[:customer_name],
        items: Array(args[:items]).map do |i|
          { numero_item: i[:number] || i["number"], codigo_produto: i[:sku] || i["sku"],
            descricao: i[:description] || i["description"], quantidade: i[:quantity] || i["quantity"],
            valor_unitario: (i[:unit_price] || i["unit_price"]).to_f }
        end,
        valor_total: args[:total_amount].to_f,
        forma_pagamento: args[:payment_method]
      }.compact
      code, res = http(:post, "#{base_uri(settings)}/v2/#{kind}", auth(settings), body)
      return failure("Focus NFe emit HTTP #{code}: #{detail(res)}") unless ok?(code)

      number = res["numero"] || res["chave_nfe_access_key"] || (args[:order_id] ? "#{kind.upcase}-#{args[:order_id]}" : kind)
      { success: true, message: "#{kind.upcase} emitted for order #{args[:order_id]}",
        data: { order_id: args[:order_id], payment_method: args[:payment_method],
                total_amount: args[:total_amount].to_f, nfc_e_number: number, nf_e_number: number,
                status: res["status"] || "emitted", access_key: res["chave_nfe_access_key"] } }
    rescue IntegrationsKit::AdapterError => e
      failure(e.message)
    end

    def base_uri(settings)
      prod = environment(settings) == "producao"
      (settings[:base_uri] || (prod ? "https://api.focusnfe.com.br" : DEFAULT_BASE_URI)).to_s.sub(%r{/+\z}, "")
    end

    def environment(settings)
      settings[:environment].to_s.empty? ? "homologacao" : settings[:environment].to_s
    end

    def require_token!(settings)
      token = settings[:token].to_s
      raise IntegrationsKit::AdapterError, "Focus NFe token não configurado" if token.empty?

      token
    end

    def auth(settings)
      require "base64"
      { "Authorization" => "Basic #{Base64.strict_encode64("#{settings[:token]}:")}" }
    end

    def http(method, url, headers, body = nil)
      IntegrationsKit::Http.request(method, url, headers: headers, body: body)
    end

    def ok?(code) = (200..299).cover?(code)

    def detail(res)
      res.is_a?(Hash) ? (res["mensagem"] || res["message"] || res.inspect) : res.to_s
    end

    def failure(message)
      { success: false, message: message, metadata: {} }
    end
  end
end
