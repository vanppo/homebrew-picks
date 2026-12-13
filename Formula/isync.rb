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

  # Apple's SASL XOAUTH2 plugin requests the private
  # SASL_CB_OAUTH2_BEARER_TOKEN callback. isync only answers the standard
  # callback ids, so register this one and answer it through the existing
  # interaction path.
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
