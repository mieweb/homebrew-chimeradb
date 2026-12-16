# ChimeraDB for Homebrew

This tap builds ChimeraDB on macOS. Choose `chimeradb` for MariaDB 11.8 or `chimeradb@10.11` for MariaDB 10.11. Each formula builds the plugin against its matching MariaDB dependency. [ChimeraDB source and release notes](https://github.com/mieweb/chimeraDB/releases/tag/v0.1.0)

## Install and start

```sh
brew tap mieweb/chimeradb
```

If Homebrew requires formula trust, review the two files in `Formula/` and run the following before installation. Homebrew can also load the sibling formula when checking conflicts.

```sh
brew trust --formula mieweb/chimeradb/chimeradb mieweb/chimeradb/chimeradb@10.11
```

Install and start the MariaDB 11.8 formula. For MariaDB 10.11, substitute `mieweb/chimeradb/chimeradb@10.11` in both commands.

```sh
brew install mieweb/chimeradb/chimeradb
brew services start mieweb/chimeradb/chimeradb
```

Run `chimeradb status` to check readiness. First startup initializes the database after Homebrew returns. If it is still starting, wait a few seconds and retry.

The service initializes its own data directory and listens on loopback, using SQL port 3306 and Mongo port 27017. If another service uses either port, edit `$(brew --prefix)/etc/chimeradb.cnf` before starting. For MariaDB 10.11, the file is `chimeradb@10.11.cnf`.

Mongo clients need a SCRAM-SHA-256 password and a MariaDB account with grants for their application database. Use the installed `chimeradb-mongo-user` helper to provision the password. [Account setup and TLS](https://github.com/mieweb/chimeraDB/blob/v0.1.0/chimera/README.md#mongo-authentication-and-tls)

## Verify and maintain

```sh
brew test mieweb/chimeradb/chimeradb
```

After a MariaDB upgrade, run `brew reinstall mieweb/chimeradb/chimeradb` and `brew services restart mieweb/chimeradb/chimeradb` to rebuild the plugin for the upgraded server. Use the corresponding versioned name for 10.11. [Homebrew packaging and service details](https://github.com/mieweb/chimeraDB/blob/v0.1.0/chimera/packaging/homebrew/README.md)
