# frozen_string_literal: true

require_relative '../../spec_helper'

describe 'foreman_proxy resource' do
  include_context 'common_stubs'

  def registration_run(**properties)
    runner = solo_runner(step_into: ['foreman_proxy']) do |node|
      node.automatic['fqdn'] = 'stale.example'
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
end
