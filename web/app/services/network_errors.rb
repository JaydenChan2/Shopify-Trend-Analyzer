require "net/http"
require "openssl"

# Every way a request can fail before there's a usable response: timeouts, DNS, refused
# or dropped connections, TLS problems, garbled HTTP. The API clients turn these into
# their own Error class, so callers only have one thing to rescue.
module NetworkErrors
  ALL = [Timeout::Error, SocketError, SystemCallError, IOError, OpenSSL::SSL::SSLError,
         Net::ProtocolError, Net::HTTPBadResponse, Net::HTTPHeaderSyntaxError].freeze
end
