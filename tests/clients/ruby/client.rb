# frozen_string_literal: true

# Ruby HTTPS client.
#
# Net::HTTP with use_ssl enabled and no explicit ca_file/ca_path will call
# OpenSSL::SSL::SSLContext#set_params which invokes set_default_verify_paths
# on the underlying OpenSSL context.  That function honours SSL_CERT_FILE.

require 'net/https'
require 'uri'

uri = URI.parse('https://testserver:8443/')
http = Net::HTTP.new(uri.host, uri.port)
http.use_ssl = true
# VERIFY_PEER is the default in Ruby >= 2.7; stated explicitly for clarity.
http.verify_mode = OpenSSL::SSL::VERIFY_PEER
# Do NOT set ca_file / ca_path so that OpenSSL's default verify paths are used.

begin
  response = http.get('/')
  puts "status: #{response.code}"
  puts "body: #{response.body}"
  exit(response.code.to_i == 200 ? 0 : 1)
rescue => e
  warn "error: #{e}"
  exit 1
end
