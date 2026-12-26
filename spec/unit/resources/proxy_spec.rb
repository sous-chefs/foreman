# frozen_string_literal: true

require_relative '../../spec_helper'

describe 'foreman_proxy resource' do
  include_context 'common_stubs'

  before { solo_runner.converge('test::unit_proxy') }

  def registration_run(fqdn: 'stale.example', **properties)
    runner = solo_runner(step_into: ['foreman_proxy']) do |node|
      node.automatic['fqdn'] = fqdn
    end
    runner.converge_block do
      foreman_proxy 'custom' do
        dns(managed: false)
        dhcp(managed: false)
        server_name 'new.example'
        properties.each { |key, value| public_send(key, value) }
      end
    end
  end

  it 'does not evaluate OAuth defaults or declare registration when disabled' do
    expect_any_instance_of(ForemanCookbook::Helpers).not_to receive(:cached_secret)
    run = registration_run(register: false, ssl_enabled: false)
    expect(run).not_to install_package('ruby-apipie-bindings')
    expect(run.resource_collection.select { |r| r.resource_name == :foreman_smartproxy }).to be_empty
  end

  it 'keeps the node name by default and prefers HTTP with both listeners' do
    expect(registration_run(http_enabled: true)).to create_foreman_smartproxy('stale.example').with(url: 'http://stale.example:8000', verify_ssl: true)
  end

  it 'uses the configured server name before Ohai refresh when requested' do
    run = registration_run(register_server_name: true, api_ca_file: '/etc/private-ca.pem')
    expect(run).to create_foreman_smartproxy('new.example').with(url: 'https://new.example:8443', ca_file: '/etc/private-ca.pem')
  end

  it 'prefers explicit registration names on HTTP-only installations' do
    run = registration_run(register_server_name: true, registered_name: 'override', http_enabled: true, ssl_enabled: false, foreman_base_url: 'https://foreman.example')
    expect(run).to create_foreman_smartproxy('override').with(url: 'http://override:8000')
  end

  it 'requires a URL when no listener is enabled' do
    expect { registration_run(ssl_enabled: false) }.to raise_error(ArgumentError, /proxy listener/)
    run = registration_run(ssl_enabled: false, registered_proxy_url: 'https://external')
    expect(run).to create_foreman_smartproxy('stale.example').with(url: 'https://external')
  end

  it 'falls back to the configured name while Ohai has an empty FQDN' do
    expect(registration_run(fqdn: ' ')).to create_foreman_smartproxy('new.example').with(url: 'https://new.example:8443')
  end

  it 'retains an explicit port on the Foreman server hostname' do
    expect(registration_run(server_name: 'foreman.example:8443')).to create_foreman_smartproxy('stale.example').with(base_url: 'https://foreman.example:8443')
  end

  it 'brackets IPv6 literals in derived endpoints' do
    expect(registration_run(server_name: '2001:db8::1', registered_name: '2001:db8::2')).to create_foreman_smartproxy('2001:db8::2').with(
      base_url: 'https://[2001:db8::1]', url: 'https://[2001:db8::2]:8443'
    )
  end

  it 'can advertise HTTPS while also serving HTTP' do
    expect(registration_run(http_enabled: true, prefer_https_registration: true)).to create_foreman_smartproxy('stale.example').with(url: 'https://stale.example:8443')
  end

  it 'configures the startup retry policy and API timeout independently' do
    expect(registration_run(registration_retries: 0, registration_retry_delay: 15, api_timeout: 30)).to create_foreman_smartproxy('stale.example').with(
      retries: 0, retry_delay: 15, timeout: 30
    )
  end

  cached(:chef_run) do
    solo_runner(step_into: ['foreman_proxy']) do |node|
      node.normal['network'] = {
        'interfaces' => {
          'eth0' => {
            'addresses' => {
              '10.0.0.2' => {
                'netmask' => '255.255.255.0',
                'broadcast' => '10.0.0.255',
              },
            },
            'routes' => [{ 'src' => '10.0.0.2', 'destination' => '10.0.0.0/24' }],
          },
        },
      }
    end.converge('test::unit_proxy')
  end

  it 'configures the smart proxy' do
    expect(chef_run).to create_foreman_repo('foreman-proxy-repository')
    expect(chef_run).to install_package('foreman-proxy')
    expect(chef_run).to install_package(%w(pxelinux syslinux-common))
    expect(chef_run).to create_tftp_server('foreman-proxy').with(
      directory: '/var/lib/tftpboot',
      directory_owner: 'foreman-proxy',
      directory_group: 'foreman-proxy'
    )

    expect(chef_run).to create_group('foreman-proxy')
    expect(chef_run).to create_user('foreman-proxy')

    expect(chef_run).to create_directory('/etc/foreman-proxy')
    expect(chef_run).to create_directory('/etc/foreman-proxy/settings.d')
    expect(chef_run).to create_template('/etc/foreman-proxy/settings.yml')

    expect(chef_run).to enable_service('foreman-proxy')
    expect(chef_run).to start_service('foreman-proxy')
  end

  it 'renders managed proxy modules' do
    expect(chef_run).to disable_foreman_proxy_settings_file('bmc')
    expect(chef_run).to enable_foreman_proxy_settings_file('dhcp')
    expect(chef_run).to enable_foreman_proxy_settings_file('dns')
    expect(chef_run).to enable_foreman_proxy_settings_file('tftp')
    expect(chef_run).to disable_foreman_proxy_settings_file('puppet')
    expect(chef_run).to disable_foreman_proxy_settings_file('puppetca')
    expect(chef_run).to disable_foreman_proxy_settings_file('realm')
    expect(chef_run).to disable_foreman_proxy_settings_file('templates')
    expect(chef_run).to enable_foreman_proxy_settings_file('chef')
  end

  { 'ubuntu' => '22.04', 'debian' => '12' }.each do |platform, version|
    it "manages a custom configuration tree and schedules delayed restarts on #{platform}" do
      run = solo_runner(platform: platform, version: version, step_into: %w(foreman_proxy foreman_proxy_settings_file)).converge_block do
        foreman_proxy 'custom' do
          config_path '/srv/proxy'
          group 'proxy-group'
          service_name 'custom-proxy'
          register false
          dhcp(managed: false, key_name: 'omapi', key_secret: 'example')
          dns(managed: false)
        end
      end

      main = run.template('/srv/proxy/settings.yml')
      expect(main.variables[:proxy][:settings_directory]).to eq('/srv/proxy/settings.d')
      expect(main).to notify('service[custom-proxy]').to(:restart).delayed
      expect(run).to create_template('/srv/proxy/settings.yml').with(owner: 'root', group: 'proxy-group', mode: '0640')
      %w(bmc dhcp dns puppet puppetca realm tftp templates chef).each do |mod|
        path = "/srv/proxy/settings.d/#{mod}.yml"
        expect(run).to create_template(path).with(owner: 'root', group: 'proxy-group', mode: '0640', sensitive: mod == 'dhcp')
        expect(run).not_to create_template("/etc/foreman-proxy/settings.d/#{mod}.yml")
        expect(run.foreman_proxy_settings_file(mod)).to notify('service[custom-proxy]').to(:restart).delayed
      end
    end
  end
end
