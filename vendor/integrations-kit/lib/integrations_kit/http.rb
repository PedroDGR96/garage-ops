require "net/http"
require "uri"
require "json"

module IntegrationsKit
  # Minimal stdlib HTTP client for provider APIs. Returns parsed JSON (or raw
  # body for non-JSON), raises AdapterError on transport failure with the
  # provider context — never leaks credentials into messages.
  class AdapterError < StandardError; end

  module Http
    module_function

    def request(method, url, headers: {}, body: nil, timeout: 30)
      uri = URI.parse(url)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = (uri.scheme == "https")
      http.open_timeout = timeout
      http.read_timeout = timeout
      req = case method
            when :get    then Net::HTTP::Get.new(uri)
            when :post   then Net::HTTP::Post.new(uri)
            when :put    then Net::HTTP::Put.new(uri)
            when :delete then Net::HTTP::Delete.new(uri)
            when :patch  then Net::HTTP::Patch.new(uri)
            else raise AdapterError, "unsupported HTTP method #{method.inspect}"
            end
      headers.each { |k, v| req[k.to_s] = v.to_s }
      if body
        req.body = body.is_a?(String) ? body : JSON.generate(body)
        req["Content-Type"] ||= "application/json"
      end
      res = http.request(req)
      parsed = begin
        JSON.parse(res.body.to_s)
      rescue JSON::ParserError
        res.body.to_s
      end
      [res.code.to_i, parsed]
    rescue AdapterError
      raise
    rescue StandardError => e
      raise AdapterError, "#{method.to_s.upcase} #{uri.host} failed: #{e.class}: #{e.message}"
    end
  end
end
