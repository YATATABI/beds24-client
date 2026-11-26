module Beds24
  # Beds24 reads the access token from a `token` header, not from `Authorization`.
  class AuthenticationMiddleware < Faraday::Middleware
    # @rbs (untyped env) -> void
    def on_request(env)
      env.request_headers['token'] = Beds24.auth_token
      env.request_headers['organization'] = Beds24.config.organization if Beds24.config.organization.present?
    end
  end

  Faraday::Request.register_middleware(beds24_authentication: AuthenticationMiddleware)
end
