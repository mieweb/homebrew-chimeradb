class ChimeradbAT1011 < Formula
  desc "MongoDB-compatible document store inside MariaDB"
  homepage "https://github.com/mieweb/chimeraDB"
  url "https://github.com/mieweb/chimeraDB/releases/download/v0.1.0/chimeradb-0.1.0.tar.gz"
  version "0.1.0"
  sha256 "32e5100a220b5329d5a9f4505878043d5a734e2524c25f07d9110276ecbba919"
  license "GPL-2.0-only"

  depends_on "bison" => :build
  depends_on "cmake" => :build
  depends_on "ninja" => :build
  depends_on "openssl@3"
  depends_on "python@3.13"
  depends_on "pkgconf" => :build
  depends_on "mariadb@10.11"
  depends_on "mongo-c-driver"
  depends_on :macos

  conflicts_with "chimeradb", because: "both install the chimeradb command"

  # The isolated test server opens loopback SQL and Mongo sockets, as MariaDB's
  # own Homebrew test does. Builds themselves require no network access.
  allow_network_access! :test

  # The server's private headers must match the installed keg exactly. Homebrew
  # owns the authenticated URL/checksum; a dependency bump selects new sources.
  mariadb_source = Formula["mariadb@10.11"].stable
  resource "mariadb-source" do
    url mariadb_source.url
    sha256 mariadb_source.checksum.to_s
  end

  def install
    maria = Formula["mariadb@10.11"]
    ENV["CHIMERA_HOMEBREW_PREFIX"] = HOMEBREW_PREFIX.to_s
    ENV["CHIMERA_BISON_PREFIX"] = Formula["bison"].opt_prefix.to_s
    ENV["CHIMERA_OPENSSL_PREFIX"] = Formula["openssl@3"].opt_prefix.to_s
    resource("mariadb-source").stage do
      system "bash", buildpath/"chimera/packaging/homebrew/build.sh",
             "--server", "10.11", "--mariadb-source", Pathname.pwd,
             "--mariadb-prefix", maria.opt_prefix, "--prefix", prefix,
             "--build-dir", buildpath/"homebrew-build"
    end
    inreplace libexec/"chimeradb-mongo-user", "#!/usr/bin/env python3",
      "#!#{Formula["python@3.13"].opt_bin}/python3.13"
    (bin/"chimeradb-mongo-user").write_env_script libexec/"chimeradb-mongo-user",
      PATH: "#{maria.opt_bin}:#{HOMEBREW_PREFIX}/bin:/usr/bin:/bin:/usr/sbin:/sbin",
      CHIMERA_DEFAULTS_FILE: etc/"#{name}.cnf"
    (bin/"chimeradb").write_env_script libexec/"chimeradb",
      PATH: "#{maria.opt_bin}:#{HOMEBREW_PREFIX}/bin:/usr/bin:/bin:/usr/sbin:/sbin",
      CHIMERA_DEFAULTS_FILE: etc/"#{name}.cnf", CHIMERA_BREW_FORMULA: name
    (buildpath/"#{name}.cnf").write <<~EOS
      [client]
      socket=#{var}/#{name}/mysql.sock
      [mysqld]
      basedir=#{maria.opt_prefix}
      datadir=#{var}/#{name}
      socket=#{var}/#{name}/mysql.sock
      pid-file=#{var}/#{name}/mariadbd.pid
      log-error=#{var}/#{name}/mariadbd.err
      bind-address=127.0.0.1
      port=3306
      plugin-dir=#{opt_lib}/chimeradb/plugin
      plugin-maturity=experimental
      plugin-load-add=chimera_mongo
      chimera-mongo-bind=127.0.0.1
      chimera-mongo-port=27017
    EOS
    # Preserve user edits on reinstall/upgrade, writing changed defaults to .default.
    etc.install buildpath/"#{name}.cnf"
    (share/"chimeradb").install "chimera/packaging/homebrew/smoke.sh"
  end

  service do
    run opt_libexec/"chimeradb-service"
    keep_alive true
    working_dir var
    log_path var/"log/chimeradb@10.11.log"
    error_log_path var/"log/chimeradb@10.11.log"
    environment_variables PATH: std_service_path_env,
      CHIMERA_MARIADB_PREFIX: Formula["mariadb@10.11"].opt_prefix,
      CHIMERA_PREFIX: opt_prefix, CHIMERA_DEFAULTS_FILE: etc/"chimeradb@10.11.cnf",
      CHIMERA_DATA_DIR: var/"chimeradb@10.11", CHIMERA_BREW_FORMULA: "chimeradb@10.11"
  end

  def caveats
    <<~EOS
      Start ChimeraDB (initializes its own data directory and catalog):
        brew services start #{name}
        chimeradb status

      SQL: 127.0.0.1:3306; Mongo: 127.0.0.1:27017.
      Config: #{etc}/#{name}.cnf
      Data: #{var}/#{name} (preserved on uninstall).
      The service initializes this dedicated data directory; keep the datadir
      setting at this path. Port and listener settings can be customized.
      The Mongo listener requires SCRAM-SHA-256; provision credentials with chimeradb-mongo-user.
      Do not also start mariadb@10.11 on these ports.

      After upgrading mariadb@10.11, rebuild this source-only plugin:
        brew reinstall #{name}
        brew services restart #{name}
      Its service checks the MariaDB version and keg revision before loading the plugin.

      Stop this service before uninstalling: brew services stop #{name}
    EOS
  end

  test do
    system "bash", share/"chimeradb/smoke.sh", "--server", "10.11",
           "--mariadb-prefix", Formula["mariadb@10.11"].opt_prefix,
           "--prefix", prefix, "--work-dir", testpath
  end
end
