# foreman_smartproxy

Registers or removes a Smart Proxy through the Foreman API.

## Actions

* `:create` registers the Smart Proxy or updates its URL when it already exists.
* `:remove` removes the Smart Proxy registration when present.

## Properties

* `smartproxy_name` - Smart Proxy name. This is the name property.
* `base_url` - Foreman base URL.
* `effective_user` - Foreman API effective user.
* `consumer_key` - OAuth consumer key.
* `consumer_secret` - OAuth consumer secret.
* `url` - Smart Proxy URL to register.
* `timeout` - API timeout. Defaults to `5000`.
* `verify_ssl` - Verify the Foreman HTTPS certificate using system trust. Defaults to `true`.
* `ca_file` - Path to a PEM CA bundle. Supplying it always enables verification.

For self-signed deployments, deploy the trusted certificate or signing CA on the Chef node and set `ca_file` before upgrading. Plain HTTP and untrusted certificates now fail by default. To opt out temporarily, set `verify_ssl false` without a CA file. Chef will warn about the insecure connection. Use the HTTPS hostname covered by the certificate. Searches require an exact name match and stop on duplicate or incomplete results.

## Example

```ruby
foreman_smartproxy 'foreman-proxy.example' do
  base_url 'https://foreman.example'
  verify_ssl true
  effective_user 'admin'
  consumer_key 'consumer-key'
  consumer_secret 'consumer-secret'
  url 'https://foreman-proxy.example:8443'
end
```
