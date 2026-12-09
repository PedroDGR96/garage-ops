module IntegrationsKit
  # Result value object for adapter outcomes. Hash subclass so every
  # consumer shape works against one type: Hash access
  # (result[:success], result.dig(:data, :state)) as used by
  # PaymentStatusPoller, plus Result.success/Result.failure builders
  # used by specs stubbing adapter returns. Adapters return plain
  # Hashes with the same keys.
  class Result < Hash
    def self.success(message:, data: nil, metadata: nil)
      build(true, message, data, metadata)
    end

    def self.failure(message:, data: nil, metadata: nil)
      build(false, message, data, metadata)
    end

    def self.build(success, message, data, metadata)
      result = new
      result[:success] = success
      result[:message] = message
      result[:data] = data if data
      result[:metadata] = metadata if metadata
      result
    end
    private_class_method :build

    def success? = (self[:success] == true)

    def failure? = !success?
  end
end
