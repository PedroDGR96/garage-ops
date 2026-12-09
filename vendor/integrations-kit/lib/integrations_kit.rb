require "integrations_kit/version"
require "integrations_kit/http"
require "integrations_kit/result"
require "integrations_kit/mercado_pago_gateway"
require "integrations_kit/focus_nfe_provider"
require "integrations_kit/ifood_marketplace_provider"
require "integrations_kit/twilio_messaging_provider"

module IntegrationsKit
  # Adapters subclass the host app's contracts at top level (PaymentGateway,
  # FiscalProvider, MarketplaceProvider, MessagingProvider); expose them under
  # the gem namespace too, which is how AdapterResolver references them.
  MercadoPagoGateway = ::MercadoPagoGateway
  FocusNFeProvider = ::FocusNFeProvider
  IfoodMarketplaceProvider = ::IfoodMarketplaceProvider
  TwilioMessagingProvider = ::TwilioMessagingProvider
end
