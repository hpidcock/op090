// Java HTTPS client.
//
// Java's JSSE uses its own trust store (~/.java.security, JAVA_HOME cacerts).
// It does NOT read SSL_CERT_FILE -- this test is expected to FAIL, documenting
// that behaviour.
import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.net.URL;
import javax.net.ssl.HttpsURLConnection;

public class Client {
    public static void main(String[] args) throws Exception {
        URL url = new URL("https://testserver:8443/");
        HttpsURLConnection conn = (HttpsURLConnection) url.openConnection();
        conn.setRequestMethod("GET");
        conn.setConnectTimeout(10_000);
        conn.setReadTimeout(10_000);

        int code = conn.getResponseCode();
        BufferedReader reader = new BufferedReader(
                new InputStreamReader(conn.getInputStream()));
        String line;
        StringBuilder sb = new StringBuilder();
        while ((line = reader.readLine()) != null) sb.append(line).append('\n');
        reader.close();

        System.out.println("status: " + code);
        System.out.print("body: " + sb);
        System.exit(code == 200 ? 0 : 1);
    }
}
