module Beds24Stubs
  JSON_HEADERS = { 'Content-Type' => 'application/json' }.freeze

  def beds24_url(path)
    "#{Beds24::BASE_URL}#{path}"
  end

  # Matches the path whatever its query; assert the query with #beds24_query.
  def beds24_pattern(path)
    /\A#{Regexp.escape(beds24_url(path))}(\?.*)?\z/
  end

  def stub_beds24(method, path, body:, status: nil, headers: {})
    stub_request(method, beds24_pattern(path))
      .to_return(status: status || (method == :post ? 201 : 200), body: body.to_json, headers: JSON_HEADERS.merge(headers))
  end

  # A request to the path, with exactly this query and JSON body when they are given.
  def a_beds24_request(method, path, query: nil, body: nil, headers: nil)
    a_request(method, beds24_pattern(path)).with(**{ headers: }.compact) do |request|
      (query.nil? || beds24_query(request) == query) && (body.nil? || beds24_body(request) == body)
    end
  end

  # The envelope of every Beds24 list.
  def beds24_list(type, data, next_page: false)
    { success: true, type:, count: data.size, pages: { nextPageExists: next_page }, data: }
  end

  # WebMock sorts the query it records, so a list comes back sorted.
  def beds24_query(request)
    Faraday::FlatParamsEncoder.decode(request.uri.query) || {}
  end

  def beds24_body(request)
    JSON.parse(request.body, symbolize_names: true)
  end
end

RSpec.configure do |config|
  config.include Beds24Stubs
end
