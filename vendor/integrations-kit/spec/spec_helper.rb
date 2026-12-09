# Standalone contract stubs BEFORE loading the kit (adapters subclass them).
unless defined?(::PaymentGateway)
  class PaymentGateway; end
  class FiscalProvider; end
  class MarketplaceProvider; end
  class MessagingProvider; end
end

require_relative "../lib/integrations_kit"

RSpec.configure do |config|
  config.disable_monkey_patching!
  config.expect_with(:rspec) { |c| c.syntax = :expect }
end
