# Load VERSION so a clean `bundle lock`/`bundle install` resolves without
# the gem's lib already on the load path (vendored fix, 2026-12-08).
$LOAD_PATH.unshift File.expand_path("lib", __dir__)
require "integrations_kit/version"

Gem::Specification.new do |spec|
  spec.name        = "integrations-kit"
  spec.version     = IntegrationsKit::VERSION
  spec.authors     = ["FoodTruck Ops Team"]
  spec.email       = ["dev@foodtruck.local"]
  spec.summary     = "Real provider adapters: Mercado Pago, Focus NFe, iFood, Twilio"
  spec.description = "Live-mode adapters behind AdapterResolver (mock stays the default)"
  spec.license     = "MIT"

  spec.files = Dir["lib/**/*", "spec/**/*", "README.md", "LICENSE"]
  spec.require_paths = ["lib"]

  spec.required_ruby_version = ">= 3.4"

  spec.add_dependency "net-smtp", "~> 0.5"
end
