require_relative 'lib/beds24/version'

Gem::Specification.new do |spec|
  spec.name        = 'beds24-client'
  spec.version     = Beds24::VERSION
  spec.authors     = ['Yatatabi']
  spec.summary     = 'Ruby client for the Beds24 API V2'
  spec.description = 'One operation per Beds24 API V2 endpoint, returning dry-monads Results, with access token ' \
                     'minting, credential slots, priority lanes, the credit limit and webhook key checks. ' \
                     'Framework-free: the host injects credentials, token storage and the rate limiter.'
  spec.license     = 'MIT'
  spec.homepage    = 'https://github.com/yatatabi/beds24-client'
  spec.required_ruby_version = '>= 4.0'
  spec.metadata['allowed_push_host'] = 'https://rubygems.org'
  spec.metadata['source_code_uri'] = 'https://github.com/yatatabi/beds24-client'
  spec.metadata['changelog_uri'] = 'https://github.com/yatatabi/beds24-client/blob/main/CHANGELOG.md'
  spec.metadata['bug_tracker_uri'] = 'https://github.com/yatatabi/beds24-client/issues'
  spec.metadata['rubygems_mfa_required'] = 'true'

  spec.files         = %w[CHANGELOG.md LICENSE README.md] + Dir['lib/**/*.rb'] + Dir['sig/**/*.rbs']
  spec.require_paths = ['lib']

  spec.add_dependency 'activesupport', '~> 8.1'
  spec.add_dependency 'dry-monads', '~> 1.10'
  spec.add_dependency 'faraday', '~> 2.14'
  spec.add_dependency 'faraday-retry', '~> 2.4'
  spec.add_dependency 'oj', '~> 3.17'
end
