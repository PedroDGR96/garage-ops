require "net/smtp"
require "base64"

# Twilio (WhatsApp/SMS) + SMTP email — implements MessagingProvider
# (send_whatsapp/send_sms/send_email/bulk_send + test_connection).
# Email uses settings[:smtp_*] (host/port/user/password/from); falls back to
# Net::SMTP defaults from settings[:smtp_address] etc.
class TwilioMessagingProvider < (MessagingProvider rescue Object)
  SMS_SEGMENT_COST = 0.05

  class << self
    def send_whatsapp(settings:, phone:, message:)
      validate!(message)
      sid = require_sid!(settings)
      from = settings[:whatsapp_from].to_s
      raise IntegrationsKit::AdapterError, "WhatsApp remetente não configurado (whatsapp_from)" if from.empty?

      body = URI.encode_www_form(From: "whatsapp:#{normalize_phone(from)}", To: "whatsapp:#{normalize_phone(phone)}", Body: message)
      code, res = http(:post, "#{api_uri(settings)}/Accounts/#{sid}/Messages.json", settings, body)
      return failure("Twilio WhatsApp HTTP #{code}: #{detail(res)}") unless ok?(code)

      { success: true, message: "WhatsApp message queued for #{phone}", sid: res["sid"] }
    rescue IntegrationsKit::AdapterError => e
      failure(e.message)
    end

    def send_sms(settings:, phone:, message:)
      validate!(message)
      sid = require_sid!(settings)
      from = settings[:sms_from].to_s
      raise IntegrationsKit::AdapterError, "SMS remetente não configurado (sms_from)" if from.empty?

      body = URI.encode_www_form(From: normalize_phone(from), To: normalize_phone(phone), Body: message)
      code, res = http(:post, "#{api_uri(settings)}/Accounts/#{sid}/Messages.json", settings, body)
      return failure("Twilio SMS HTTP #{code}: #{detail(res)}") unless ok?(code)

      segments = [(message.length.to_f / 160).ceil, 1].max
      { success: true, message: "SMS queued for #{phone}", cost: (segments * SMS_SEGMENT_COST).round(2), sid: res["sid"] }
    rescue IntegrationsKit::AdapterError => e
      failure(e.message)
    end

    def send_email(settings:, email:, message:)
      validate!(message)
      host = settings[:smtp_address].to_s
      raise IntegrationsKit::AdapterError, "SMTP não configurado (smtp_address)" if host.empty?

      from = settings[:smtp_from] || settings[:email_from] || "no-reply@localhost"
      smtp = Net::SMTP.new(host, (settings[:smtp_port] || 587).to_i)
      smtp.enable_starttls unless settings[:smtp_tls] == false
      smtp.start(settings[:smtp_domain], settings[:smtp_user_name], settings[:smtp_password], :login) do |s|
        s.send_message("From: #{from}\r\nTo: #{email}\r\nSubject: #{settings[:email_subject] || 'Aviso'}\r\n\r\n#{message}", from, email)
      end
      { success: true, message: "Email queued for #{email}" }
    rescue IntegrationsKit::AdapterError, StandardError => e
      failure(e.message)
    end

    def bulk_send(settings:, messages:)
      messages.map do |message|
        case message[:type].to_s
        when "whatsapp" then send_whatsapp(settings: settings, phone: message.fetch(:to), message: message.fetch(:body))
        when "sms"      then send_sms(settings: settings, phone: message.fetch(:to), message: message.fetch(:body))
        when "email"    then send_email(settings: settings, email: message.fetch(:to), message: message.fetch(:body))
        else { success: false, message: "Unsupported message type: #{message[:type]}" }
        end
      end
    rescue KeyError, IntegrationsKit::AdapterError => e
      [{ success: false, message: e.message }]
    end

    def test_connection(settings:)
      sid = settings[:twilio_account_sid].to_s
      token = settings[:twilio_auth_token].to_s
      return failure("Credenciais do Twilio não configuradas") if sid.empty? || token.empty?

      code, = http(:get, "#{api_uri(settings)}/Accounts/#{sid}.json", settings)
      ok?(code) ? { success: true, message: "Twilio configurado" } : failure("Twilio HTTP #{code} ao validar a conta")
    rescue IntegrationsKit::AdapterError => e
      failure(e.message)
    end

    private

    def api_uri(settings)
      (settings[:api_uri] || "https://api.twilio.com/2010-04-01").to_s.sub(%r{/+\z}, "")
    end

    def require_sid!(settings)
      sid = settings[:twilio_account_sid].to_s
      token = settings[:twilio_auth_token].to_s
      raise IntegrationsKit::AdapterError, "Credenciais do Twilio não configuradas" if sid.empty? || token.empty?

      sid
    end

    def http(method, url, settings, body = nil)
      IntegrationsKit::Http.request(method, url,
                                     headers: { "Authorization" => "Basic #{Base64.strict_encode64("#{settings[:twilio_account_sid]}:#{settings[:twilio_auth_token]}")}" },
                                     body: body)
    end

    def normalize_phone(phone)
      p = phone.to_s.gsub(/[\s()\-]/, "")
      p.start_with?("+") ? p : "+#{p}"
    end

    def validate!(message)
      raise IntegrationsKit::AdapterError, "message must not be blank" if message.to_s.strip.empty?
    end

    def ok?(code) = (200..299).cover?(code)

    def detail(res)
      res.is_a?(Hash) ? (res["message"] || res["more_info"] || res.inspect) : res.to_s
    end

    def failure(message)
      { success: false, message: message }
    end
  end
end
