# foreman_proxy

Installs and configures Foreman Smart Proxy.

## Actions

* `:install` installs Smart Proxy, writes global and module settings, optionally manages DNS/DHCP/TFTP helpers, starts the service, and optionally registers the proxy with Foreman.

## Properties

* `version` - Optional package version.
* `config_path` - Smart Proxy config path. Defaults to `/etc/foreman-proxy`.
* `daemon` - Whether Smart Proxy should run as a daemon. Defaults to `true`.
* `user` - Smart Proxy user. Defaults to `foreman-proxy`.
* `group` - Smart Proxy group. Defaults to `foreman-proxy`.
* `group_users` - Extra group members.
* `plugins` - Smart Proxy plugin packages. Defaults to an empty array because package names vary by release.
* `register` - Whether to register with Foreman. Defaults to `true`.
* `api_package` - API client package used for registration. Defaults to `ruby-apipie-bindings`.
* `service_name` - Service name. Defaults to `foreman-proxy`.
* `server_name` - Foreman server FQDN. Defaults to `foreman.example`.
* `http_enabled` - Whether HTTP is enabled. Defaults to `false`.
* `http_port` - HTTP port. Defaults to `8000`.
* `ssl_enabled` - Whether HTTPS is enabled. Defaults to `true`.
* `https_port` - HTTPS port. Defaults to `8443`.
* `trusted_hosts` - Trusted Foreman hosts.
* `foreman_base_url` - Foreman base URL override.
* `registered_name` - Smart Proxy name override.
* `registered_proxy_url` - Smart Proxy URL override.
* `oauth_effective_user` - Foreman API effective user. Defaults to `admin`.
* `oauth_consumer_key` - Foreman OAuth consumer key.
* `oauth_consumer_secret` - Foreman OAuth consumer secret.
* `virsh_network` - Libvirt network name. Defaults to `default`.
* `log_file` - Smart Proxy log path.
* `log_level` - Smart Proxy log level. Defaults to `ERROR`.
* `ssl`, `dns`, `dhcp`, `tftp`, `bmc`, `chef_module`, `puppet`, `puppetca`, `realm`, `templates_module` - Module configuration hashes.
* `ssl_data_bag_name` - SSL data bag name. Defaults to `foreman-proxy`.
* `ssl_data_bag_item` - SSL data bag item. Defaults to the Chef environment.
* `use_repo` - Whether to configure Foreman APT repositories. Defaults to `true`.
* `repo_uri` - Foreman repository URI. Defaults to `http://deb.theforeman.org/`.
* `repo_key` - Foreman repository signing key URL.
* `repo_release` - Foreman release. Defaults to `3.18`.
* `repo_distribution` - APT distribution. Defaults to the platform codename.

## Registration

With `register false`, the cookbook skips registration and its OAuth secret defaults. An explicit `registered_proxy_url` takes priority. Otherwise registration uses HTTP when enabled, then HTTPS. With both listeners disabled, supply a URL or disable registration.

Set `register_server_name true` for a co-located proxy whose configured Foreman hostname should override stale Ohai data on first boot. The default uses the node FQDN for separate proxy hosts. An explicit `registered_name` wins in both cases.

An empty Ohai FQDN falls back to `server_name`. Derived registration and Foreman URLs accept IPv6 literals.
Set `prefer_https_registration true` to advertise HTTPS on a dual-listener proxy.
Adjust `registration_retries` and `registration_retry_delay` (seconds) for Foreman startup.
Defaults are three retries at five-second intervals. `api_timeout` forwards the API client timeout, default 5000.

Registration now verifies the Foreman API certificate against system trust by default. Supply `api_ca_file` to trust a private CA. Use an HTTPS `foreman_base_url` even when the proxy itself only listens on HTTP. For temporary compatibility only, `api_verify_ssl false` disables verification and logs a warning. A supplied CA always enables verification.

## Example

```ruby
foreman_proxy 'default' do
  server_name 'foreman.example'
  register false
  dns(enabled: true, managed: true, interface: 'eth0')
  dhcp(enabled: true, managed: true, interface: 'eth0', range: '10.0.0.10 10.0.0.20')
  tftp(enabled: true)
end
```

## Configuration changes

The main file and all nine module files are written under the configured directory with root ownership, the proxy group and mode 0640. Configure the service separately to read a non-default main file. Changes to these files request a delayed restart of the named proxy service. Chef coalesces requests for the same service and action. DHCP settings suppress template diffs even when a key is removed.
