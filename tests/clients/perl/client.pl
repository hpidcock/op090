#!/usr/bin/env perl
# Perl HTTPS client — uses IO::Socket::SSL directly.
#
# IO::Socket::SSL calls Net::SSLeay::CTX_set_default_verify_paths() when no
# explicit CA file/path is set, which invokes OpenSSL's
# SSL_CTX_set_default_verify_paths().  That function honours SSL_CERT_FILE.
#
# IMPORTANT NOTE on LWP::UserAgent:
#   LWP (the common Perl HTTP client) explicitly discovers the system CA
#   bundle (e.g. /etc/ssl/certs/ca-certificates.crt) and passes it as
#   SSL_ca_file to IO::Socket::SSL, which bypasses SSL_CERT_FILE entirely.
#   Therefore LWP does NOT honour SSL_CERT_FILE — only IO::Socket::SSL used
#   directly (or with no SSL_ca_file override) does.

use strict;
use warnings;
use IO::Socket::SSL;

# Connect without specifying SSL_ca_file so OpenSSL's default verify paths
# are used, which includes reading SSL_CERT_FILE from the environment.
my $sock = IO::Socket::SSL->new(
    PeerHost        => 'testserver',
    PeerPort        => 8443,
    SSL_verify_mode => IO::Socket::SSL::SSL_VERIFY_PEER,
    # SSL_ca_file intentionally omitted — defaults to SSL_CTX_set_default_verify_paths()
) or do {
    print STDERR "error: $IO::Socket::SSL::SSL_ERROR\n";
    exit 1;
};

# Send a minimal HTTP/1.0 GET request.
print $sock "GET / HTTP/1.0\r\nHost: testserver\r\n\r\n";

my $response = '';
while (my $line = <$sock>) { $response .= $line; }
close $sock;

print $response;

if ($response =~ /200 OK/) {
    exit 0;
} else {
    print STDERR "error: unexpected response (no 200 OK)\n";
    exit 1;
}
