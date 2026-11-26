module Beds24
  module Operation
    def self.included(base)
      base.include Dry::Monads[:result]
      base.prepend(Call)
    end

    module Call
      def call(*, **, &)
        super
      rescue StandardError => e
        Failure(e)
      end
    end

    def call!(...)
      result = call(...)
      raise result.failure if result.failure?

      result
    end

    private

    # @rbs (::Symbol request_method, ::String path, ?untyped params, ?query: ::Hash[::Symbol, untyped]?, ?retries: ::Integer, ?timeout: ::Integer) -> untyped
    def request(...)
      Beds24.do_request(...).value_or { |error| raise error }.body
    end

    # Every Beds24 POST takes an array of items and answers with one result per item, in the same order.
    # @rbs (::String path, ::Hash[::Symbol, untyped] item, **untyped) -> ::Hash[::Symbol, untyped]
    def write(path, item, **)
      Array.wrap(request(:post, path, [item], **)).first || {}
    end

    def argument!(fatal: false, **attrs)
      key, reason = attrs.first
      raise Beds24::ArgumentError.new("#{key}: #{reason}", fatal:)
    end

    def error!(message, fatal: false)
      raise Beds24::Error.new(message, fatal:)
    end
  end
end
