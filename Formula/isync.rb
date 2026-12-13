class Isync < Formula
  desc "Synchronize a maildir with an IMAP server"
  homepage "https://isync.sourceforge.io/"
  url "https://downloads.sourceforge.net/project/isync/isync/1.5.1/isync-1.5.1.tar.gz"
  sha256 "28cc90288036aa5b6f5307bfc7178a397799003b96f7fd6e4bd2478265bb22fa"
  license "GPL-2.0-or-later"
  revision 3

  depends_on "berkeley-db@5"
  depends_on "openssl@4"

  uses_from_macos "cyrus-sasl"

  # Backport the OpenSSL 4 fix from upstream, then register the Apple SASL
  # OAuth2 bearer-token callback that isync does not know about. The token
  # is answered through the existing SASL interaction path.
  patch :DATA

  def install
    system "./configure", "--disable-silent-rules", *std_configure_args
    system "make", "install"
  end

  service do
    run [opt_bin/"mbsync", "-a"]
    run_type :interval
    interval 300
    keep_alive false
    environment_variables PATH: std_service_path_env
    log_path File::NULL
    error_log_path File::NULL
  end

  test do
    system bin/"mbsync-get-cert", "duckduckgo.com:443"
  end
end

__END__
diff --git a/src/socket.c b/src/socket.c
index 1ef0e95..69cf9cb 100644
--- a/src/socket.c
+++ b/src/socket.c
@@ -24,6 +24,7 @@
 	|| (defined(LIBRESSL_VERSION_NUMBER) && LIBRESSL_VERSION_NUMBER < 0x2070100fL)
 #  define X509_OBJECT_get0_X509(o) ((o)->data.x509)
 #  define X509_STORE_get0_objects(o) ((o)->objs)
+#  define ASN1_STRING_get0_data(s) ((const unsigned char *)ASN1_STRING_data(s))
 # endif
 #endif
 
@@ -141,8 +142,8 @@ verify_hostname( X509 *cert, const char *hostname )
 		for (i = 0; i < num_subj_alt_names; i++) {
 			GENERAL_NAME *subj_alt_name = sk_GENERAL_NAME_value( subj_alt_names, i );
 			if (subj_alt_name->type == GEN_DNS &&
-			    strlen( (const char *)subj_alt_name->d.ia5->data ) == (size_t)subj_alt_name->d.ia5->length &&
-			    host_matches( hostname, (const char *)(subj_alt_name->d.ia5->data) ))
+			    strlen( (const char *)ASN1_STRING_get0_data( subj_alt_name->d.ia5 ) ) == (size_t)ASN1_STRING_length( subj_alt_name->d.ia5 ) &&
+			    host_matches( hostname, (const char *)ASN1_STRING_get0_data( subj_alt_name->d.ia5 ) ))
 			{
 				found = 1;
 				break;
diff --git a/src/drv_imap.c b/src/drv_imap.c
--- a/src/drv_imap.c
+++ b/src/drv_imap.c
@@ -2388,6 +2388,9 @@
 	{ SASL_CB_USER,     NULL, NULL },
 	{ SASL_CB_AUTHNAME, NULL, NULL },
 	{ SASL_CB_PASS,     NULL, NULL },
+#ifdef SASL_CB_OAUTH2_BEARER_TOKEN
+	{ SASL_CB_OAUTH2_BEARER_TOKEN, NULL, NULL },
+#endif
 	{ SASL_CB_LIST_END, NULL, NULL }
 };
 
@@ -2405,6 +2408,9 @@
 		case SASL_CB_AUTHNAME:  // who is really logging in
 			val = ensure_user( srvc );
 			break;
+#ifdef SASL_CB_OAUTH2_BEARER_TOKEN
+		case SASL_CB_OAUTH2_BEARER_TOKEN:  // APPLE: OAuth2 access token
+#endif
 		case SASL_CB_PASS:
 			val = ensure_password( srvc );
 			break;
