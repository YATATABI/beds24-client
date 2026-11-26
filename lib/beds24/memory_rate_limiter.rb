module Beds24
  class MemoryRateLimiter
    def initialize
      @windows = {}
    end

    # A refused call is not counted: it was never sent, and slots that share a key keep their own thresholds.
    # @rbs (key: ::Symbol, threshold: ::Integer, interval: untyped) -> void
    def throttle!(key:, threshold:, interval:)
      now = Time.now
      window_start, count = @windows.fetch(key, [now, 0])

      if now >= window_start + interval
        window_start = now
        count = 0
      end

      raise ThrottledError.new(key:, threshold:, interval:, retry_after: (window_start + interval) - now) if count >= threshold

      @windows[key] = [window_start, count + 1]
    end
  end
end
