// C# HTTPS client on Mono.
//
// Mono manages its own certificate trust store and does NOT read SSL_CERT_FILE.
// This test is expected to FAIL, documenting that behaviour.
using System;
using System.IO;
using System.Net;

class Client {
    static int Main() {
        try {
            ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12;

            var req = (HttpWebRequest)WebRequest.Create("https://testserver:8443/");
            req.Method = "GET";
            req.Timeout = 10000;

            using (var resp = (HttpWebResponse)req.GetResponse())
            using (var reader = new StreamReader(resp.GetResponseStream())) {
                string body = reader.ReadToEnd();
                Console.WriteLine("status: " + (int)resp.StatusCode);
                Console.Write("body: " + body);
                return resp.StatusCode == HttpStatusCode.OK ? 0 : 1;
            }
        } catch (Exception e) {
            Console.Error.WriteLine("error: " + e.Message);
            return 1;
        }
    }
}
