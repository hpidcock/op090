/*
 * C++ HTTPS client using Boost.Beast + OpenSSL.
 *
 * ssl::context::set_default_verify_paths() calls OpenSSL's
 * SSL_CTX_set_default_verify_paths(), which reads SSL_CERT_FILE (and
 * SSL_CERT_DIR) from the environment before falling back to the compiled-in
 * default paths.
 */
#include <boost/beast/core.hpp>
#include <boost/beast/http.hpp>
#include <boost/beast/ssl.hpp>
#include <boost/beast/version.hpp>
#include <boost/asio/connect.hpp>
#include <boost/asio/ip/tcp.hpp>
#include <boost/asio/ssl/error.hpp>
#include <boost/asio/ssl/stream.hpp>
#include <cstdlib>
#include <iostream>
#include <string>

namespace beast = boost::beast;
namespace http  = beast::http;
namespace net   = boost::asio;
namespace ssl   = net::ssl;
using     tcp   = net::ip::tcp;

int main()
{
    const std::string host   = "testserver";
    const std::string port   = "8443";
    const std::string target = "/";

    try {
        net::io_context ioc;

        ssl::context ctx{ssl::context::tls_client};

        // Reads SSL_CERT_FILE / SSL_CERT_DIR from the environment, then falls
        // back to the compiled-in OpenSSL default certificate directory.
        ctx.set_default_verify_paths();
        ctx.set_verify_mode(ssl::verify_peer);

        tcp::resolver resolver{ioc};
        beast::ssl_stream<beast::tcp_stream> stream{ioc, ctx};

        // Enable SNI (required for certificate hostname matching on many servers)
        if (!SSL_set_tlsext_host_name(stream.native_handle(), host.c_str())) {
            beast::error_code ec{static_cast<int>(::ERR_get_error()),
                                 net::error::get_ssl_category()};
            throw beast::system_error{ec};
        }

        auto const results = resolver.resolve(host, port);
        beast::get_lowest_layer(stream).connect(results);

        // TLS handshake — certificate chain is verified here against the CA
        // loaded via SSL_CERT_FILE
        stream.handshake(ssl::stream_base::client);

        // Send HTTP/1.1 GET request
        http::request<http::empty_body> req{http::verb::get, target, 11};
        req.set(http::field::host, host);
        req.set(http::field::user_agent, BOOST_BEAST_VERSION_STRING);
        req.set(http::field::connection, "close");
        http::write(stream, req);

        // Read the response
        beast::flat_buffer buf;
        http::response<http::string_body> res;
        http::read(stream, buf, res);

        std::cout << "status: " << res.result_int() << "\n";
        std::cout << "body: " << res.body();

        beast::error_code ec;
        stream.shutdown(ec);  // ignore shutdown errors (server may close first)

        return (res.result() == http::status::ok) ? EXIT_SUCCESS : EXIT_FAILURE;

    } catch (std::exception const& e) {
        std::cerr << "error: " << e.what() << "\n";
        return EXIT_FAILURE;
    }
}
